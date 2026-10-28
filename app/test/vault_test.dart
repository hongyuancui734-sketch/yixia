import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:yixia/application/vault_controller.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/security/failure.dart';
import 'package:yixia/storage/vault_database.dart';

import 'support/test_vault.dart';

void main() {
  test('new encrypted vault is empty and survives a full repository restart offline', () async {
    final fixture = await makeTestVault(seeded: false);
    addTearDown(fixture.dispose);
    final repo = fixture.controller.repository!;
    expect(repo.items, isEmpty);
    final id = repo.newId();
    repo.save(
      VaultItem(
        id: id,
        title: '虚构的测试记录',
        kind: ItemKind.note,
        fields: const {
          '内容': 'FICTIONAL-searchable-note',
          '备用信息': 'FICTIONAL-HIDDEN-VALUE',
        },
        sensitiveFields: const {'备用信息'},
        tags: const ['虚构标签'],
      ),
    );
    expect(repo.search('searchable').single.id, id);
    expect(repo.search('FICTIONAL-HIDDEN-VALUE'), isEmpty);
    await fixture.restart();
    final reopened = fixture.controller.repository!;
    expect(reopened.byId(id).fields['备用信息'], 'FICTIONAL-HIDDEN-VALUE');
    expect(reopened.search('虚构标签').single.id, id);
    expect(reopened.byId(id).createdAt, isNotEmpty);
    fixture.controller.lock();
    for (final file
        in fixture.directory.listSync(recursive: true).whereType<File>()) {
      final raw = utf8.decode(file.readAsBytesSync(), allowMalformed: true);
      for (final marker in [
        '虚构的测试记录',
        'FICTIONAL-HIDDEN-VALUE',
        'FICTIONAL-searchable-note',
        '虚构标签',
        testPassword,
      ]) {
        expect(
          raw.contains(marker),
          isFalse,
          reason: 'Plaintext found in encrypted fixture',
        );
      }
    }
  });

  test('wrong password never exposes records or modifies ciphertext', () async {
    final fixture = await makeTestVault(locked: true);
    addTearDown(fixture.dispose);
    final database = File(fixture.controller.keys.databasePath);
    final before = database.readAsBytesSync();
    await fixture.controller.unlock('FICTIONAL-WRONG-password');
    expect(fixture.controller.status, VaultStatus.locked);
    expect(fixture.controller.error?.code, FailureCode.wrongPassword);
    expect(fixture.controller.repository, isNull);
    expect(database.readAsBytesSync(), before);
    await fixture.controller.unlock(testPassword);
    expect(fixture.controller.repository!.items.length, 5);
  });

  test('lock clears records and index and invalidates retained repository references', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    final stale = fixture.controller.repository!;
    fixture.controller.lock();
    expect(fixture.controller.repository, isNull);
    expect(() => stale.items, throwsA(isA<VaultFailure>()));
    expect(() => stale.search('Figma'), throwsA(isA<VaultFailure>()));
    await fixture.controller.unlock(testPassword);
    expect(fixture.controller.repository!.items, hasLength(5));
  });

  test('encrypted history compares and restores; purge and record deletion persist', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    var repo = fixture.controller.repository!;
    final original = repo.items.first;
    repo.save(
      original.copy(
        title: 'FICTIONAL-UPDATED',
        fields: {'账号': 'fiction@example.invalid', '密码': 'FICTIONAL-NEW-VALUE'},
      ),
    );
    expect(
      repo.history(original.id).single.fields['密码'],
      original.fields['密码'],
    );
    await fixture.restart();
    repo = fixture.controller.repository!;
    repo.restore(original.id, repo.history(original.id).single);
    expect(repo.byId(original.id).revision, 3);
    expect(repo.byId(original.id).fields['密码'], original.fields['密码']);
    expect(repo.history(original.id).first.title, 'FICTIONAL-UPDATED');
    repo.clearHistory(original.id);
    await fixture.restart();
    repo = fixture.controller.repository!;
    expect(repo.history(original.id), isEmpty);
    expect(repo.byId(original.id).revision, 3);
    repo.delete(original.id);
    await fixture.restart();
    expect(fixture.controller.repository!.search('Figma'), isEmpty);
    expect(fixture.controller.repository!.history(original.id), isEmpty);
  });

  test(
    'failed SQLite transaction rolls back both data and in-memory view',
    () async {
      final fixture = await makeTestVault();
      addTearDown(fixture.dispose);
      final repo = fixture.controller.repository!;
      final original = repo.items.first;
      final db = sqlite3.open(fixture.controller.keys.databasePath);
      VaultDatabase.configureCipher(db, repo.crypto, repo.key);
      db.execute(
        "CREATE TRIGGER fail_write BEFORE INSERT ON entries BEGIN SELECT RAISE(ABORT, 'fixture'); END",
      );
      db.close();
      expect(
        () => repo.save(original.copy(title: 'FICTIONAL-MUST-NOT-COMMIT')),
        throwsA(isA<VaultFailure>()),
      );
      expect(repo.byId(original.id).title, original.title);
      expect(repo.history(original.id), isEmpty);
      await fixture.restart();
      expect(
        fixture.controller.repository!.byId(original.id).title,
        original.title,
      );
    },
  );

  for (final damage in ['ciphertext', 'missing row', 'sqlite header']) {
    test(
      'corruption ($damage) fails closed and preserves damaged files',
      () async {
        final fixture = await makeTestVault(locked: true);
        addTearDown(fixture.dispose);
        final path = fixture.controller.keys.databasePath;
        if (damage == 'sqlite header') {
          final bytes = File(path).readAsBytesSync();
          bytes[0] ^= 0xff;
          File(path).writeAsBytesSync(bytes, flush: true);
        } else {
          final key = await fixture.controller.keys.passwordKey(
            fixture.controller.header!,
            testPassword,
          );
          final db = sqlite3.open(path);
          VaultDatabase.configureCipher(db, fixture.controller.crypto, key);
          key.dispose();
          if (damage == 'missing row') {
            db.execute(
              'DELETE FROM entries WHERE slot = (SELECT slot FROM entries LIMIT 1)',
            );
          } else {
            db.execute(
              'UPDATE entries SET ciphertext = zeroblob(length(ciphertext))',
            );
          }
          db.close();
        }
        final damaged = File(path).readAsBytesSync();
        await fixture.controller.unlock(testPassword);
        expect(fixture.controller.status, VaultStatus.locked);
        expect(fixture.controller.error?.code, FailureCode.corrupt);
        expect(fixture.controller.repository, isNull);
        expect(File(path).existsSync(), isTrue);
        expect(File(path).readAsBytesSync(), damaged);
      },
    );
  }

  test('untrusted KDF parameters rejected before allocation without replacing header', () async {
    final fixture = await makeTestVault(locked: true);
    addTearDown(fixture.dispose);
    final file = File(fixture.controller.keys.headerPath);
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    data['kdf']['memory'] = 1 << 50;
    final changed = jsonEncode(data);
    file.writeAsStringSync(changed, flush: true);
    await fixture.controller.unlock(testPassword);
    expect(fixture.controller.error?.code, FailureCode.unsupported);
    expect(file.readAsStringSync(), changed);
  });

  test('biometric cancellation, successful unwrap, revocation and password fallback', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    final controller = fixture.controller;
    await controller.enableBiometric();
    expect(controller.biometricEnabled, isTrue);
    final alias = controller.header!.biometricAlias;
    controller.lock();
    fixture.device.cancelNext = true;
    await controller.unlockBiometric();
    expect(controller.error?.code, FailureCode.cancelled);
    expect(controller.repository, isNull);
    await controller.unlockBiometric();
    expect(controller.status, VaultStatus.unlocked);
    await controller.disableBiometric();
    expect(fixture.device.keys.containsKey(alias), isFalse);
    controller.lock();
    await controller.unlock(testPassword);
    expect(controller.status, VaultStatus.unlocked);
  });

  test(
    'authentication completion after explicit lock never reopens the vault',
    () async {
      final fixture = await makeTestVault(locked: true);
      addTearDown(fixture.dispose);
      final delayed = fixture.device.delay = Completer<void>();
      final unlock = fixture.controller.unlock(testPassword);
      fixture.controller.lock();
      delayed.complete();
      await unlock;
      expect(fixture.controller.repository, isNull);
      expect(fixture.controller.status, VaultStatus.locked);
    },
  );

  test(
    'auto-lock and screenshot preferences are encrypted and persist',
    () async {
      final fixture = await makeTestVault();
      addTearDown(fixture.dispose);
      fixture.controller.setLockMinutes(1);
      await fixture.controller.setScreenProtection(false);
      await fixture.restart();
      expect(fixture.controller.lockMinutes, 1);
      expect(fixture.controller.screenProtection, isFalse);
      fixture.controller.lock();
      await Future<void>.delayed(Duration.zero);
      expect(fixture.device.protected, isTrue);
    },
  );

  test('missing Keystore material cannot bypass master password', () async {
    final fixture = await makeTestVault(locked: true);
    addTearDown(fixture.dispose);
    fixture.device.dispose();
    await fixture.controller.unlock(testPassword);
    expect(fixture.controller.error?.code, FailureCode.deviceKey);
    expect(fixture.controller.repository, isNull);
  });

  test(
    'cancelled enrollment preserves password wrapper and all existing data',
    () async {
      final fixture = await makeTestVault();
      addTearDown(fixture.dispose);
      final original = fixture.controller.header!.toJson();
      final items = fixture.controller.repository!.items
          .map((e) => e.toJson())
          .toList();
      fixture.device.cancelNext = true;
      await expectLater(
        fixture.controller.enableBiometric(),
        throwsA(isA<VaultFailure>()),
      );
      expect(fixture.controller.keys.read().toJson(), original);
      expect(fixture.device.keys.keys, [
        fixture.controller.header!.passwordAlias,
      ]);
      await fixture.restart();
      expect(
        fixture.controller.repository!.items.map((e) => e.toJson()).toList(),
        items,
      );
    },
  );

  test('invalidated biometric key can be re-enabled with password without migration', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    final controller = fixture.controller;
    final passwordBox = controller.header!.passwordBox;
    final items = controller.repository!.items.map((e) => e.toJson()).toList();
    await controller.enableBiometric();
    await fixture.device.deleteKey(controller.header!.biometricAlias!);
    controller.lock();
    await controller.unlockBiometric();
    expect(controller.error?.code, FailureCode.biometricInvalidated);
    expect(controller.repository, isNull);
    await controller.unlock(testPassword);
    expect(controller.status, VaultStatus.unlocked);
    await controller.disableBiometric();
    await controller.enableBiometric();
    controller.lock();
    await controller.unlockBiometric();
    expect(controller.status, VaultStatus.unlocked);
    expect(controller.header!.passwordBox, passwordBox);
    expect(controller.repository!.items.map((e) => e.toJson()).toList(), items);
  });
}
