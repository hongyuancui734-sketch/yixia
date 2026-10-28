import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:yixia/application/vault_controller.dart';
import 'package:yixia/services/backup_service.dart';
import 'package:yixia/services/secure_http.dart';
import 'package:yixia/services/sync_service.dart';

import 'support/test_vault.dart';

class DavHttp extends SecureHttp {
  Map<String, String>? sentHeaders;
  int status = 201;
  @override
  Future<HttpResult> request(
    String method,
    Uri uri, {
    Map<String, String> headers = const {},
    List<int>? body,
    int maxBytes = 4194304,
  }) async {
    sentHeaders = headers;
    return HttpResult(status, Uint8List(0), null);
  }
}

void main() {
  test('locked recovery replaces device key and preserves original encrypted archive', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    final controller = fixture.controller;
    final originalId = controller.header!.id;
    final snapshot = controller.repository!.snapshot();
    controller.lock();
    fixture.device.dispose();
    await controller.recover(snapshot, 'FICTIONAL-RECOVERY-NEW-PASSWORD');
    expect(controller.status, VaultStatus.unlocked);
    expect(controller.header!.id, isNot(originalId));
    expect(controller.repository!.items.length, 5);
    expect(
      fixture.directory.listSync().whereType<Directory>().any(
        (d) => d.path.contains('replaced-'),
      ),
      isTrue,
    );
    controller.lock();
    await controller.unlock('FICTIONAL-RECOVERY-NEW-PASSWORD');
    expect(controller.repository!.items.length, 5);
  });
  test('SQLCipher hides schema and refuses unkeyed SQLite reads', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    final file = File(fixture.controller.keys.databasePath);
    expect(
      utf8.decode(
        file.readAsBytesSync().take(16).toList(),
        allowMalformed: true,
      ),
      isNot(startsWith('SQLite format')),
    );
    final db = sqlite3.open(file.path);
    addTearDown(db.close);
    expect(
      () => db.select('SELECT * FROM sqlite_master'),
      throwsA(isA<SqliteException>()),
    );
  });
  test(
    'backup restores all records and history on an independent device key',
    () async {
      final source = await makeTestVault(),
          target = await makeTestVault(seeded: false);
      addTearDown(source.dispose);
      addTearDown(target.dispose);
      final repo = source.controller.repository!;
      final first = repo.items.first;
      repo.save(first.copy(title: '虚构编辑记录'));
      repo.updateSettings({
        'textConfig': {'apiKey': 'FICTIONAL-TEST-SECRET'},
      });
      final backup = BackupService(repo.crypto);
      final bytes = await backup.encrypt(repo.snapshot(), testPassword);
      expect(utf8.decode(bytes).contains('FICTIONAL-TEST-SECRET'), isFalse);
      final snapshot = await backup.decrypt(bytes, testPassword);
      final next = target.controller.repository!;
      final plan = mergeSnapshots(
        next.crypto,
        next.snapshot(),
        snapshot,
        restoreSettings: true,
      );
      next.applySnapshot(plan.snapshot, expectedGeneration: next.generation);
      await target.restart();
      expect(target.controller.repository!.items.length, 5);
      expect(
        target.controller.repository!.history(first.id).single.title,
        first.title,
      );
      expect(
        target.controller.repository!.settings['textConfig']['apiKey'],
        'FICTIONAL-TEST-SECRET',
      );
    },
  );
  test(
    'wrong backup passphrase, tampered ciphertext and hostile KDF reject',
    () async {
      final fixture = await makeTestVault();
      addTearDown(fixture.dispose);
      final backup = BackupService(fixture.controller.crypto);
      final bytes = await backup.encrypt(
        fixture.controller.repository!.snapshot(),
        testPassword,
      );
      await expectLater(
        backup.decrypt(bytes, 'FICTIONAL-WRONG'),
        throwsA(isA<ServiceFailure>()),
      );
      final data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final cipher = base64Decode(data['box']['ciphertext'] as String);
      cipher[5] ^= 1;
      data['box']['ciphertext'] = base64Encode(cipher);
      await expectLater(
        backup.decrypt(
          Uint8List.fromList(utf8.encode(jsonEncode(data))),
          testPassword,
        ),
        throwsA(isA<ServiceFailure>()),
      );
      data['memory'] = 1 << 50;
      await expectLater(
        backup.decrypt(
          Uint8List.fromList(utf8.encode(jsonEncode(data))),
          testPassword,
        ),
        throwsA(isA<ServiceFailure>()),
      );
    },
  );
  test('merge propagates ordinary edits, preserves concurrent edits, and deletion conflicts', () async {
    final f = await makeTestVault();
    addTearDown(f.dispose);
    final repo = f.controller.repository!;
    final baseline = repo.snapshot();
    final original = repo.items.first;
    repo.save(original.copy(title: 'local-change'));
    final local = repo.snapshot();
    final remoteItem = original.copy(
      title: 'remote-change',
      revision: 2,
      updated: DateTime.now().toUtc().toIso8601String(),
    );
    final remote = VaultSnapshot(
      items: [remoteItem, ...baseline.items.skip(1)],
      histories: {
        original.id: [original],
      },
      deleted: {},
    );
    final plan = mergeSnapshots(repo.crypto, local, remote);
    expect(plan.conflicts, 1);
    expect(plan.snapshot.items.length, 6);
    expect(
      plan.snapshot.items.where((v) => v.title.contains('local-change')),
      hasLength(1),
    );
    expect(
      plan.snapshot.items.where((v) => v.title.contains('remote-change')),
      hasLength(1),
    );
    final ordinary = mergeSnapshots(repo.crypto, baseline, local);
    expect(ordinary.changed, 1);
    expect(ordinary.conflicts, 0);
    repo.delete(original.id);
    final deleted = repo.snapshot();
    final synced = mergeSnapshots(repo.crypto, local, deleted);
    expect(synced.removed, 1);
    expect(synced.conflicts, 0);
    final conflicted = mergeSnapshots(repo.crypto, remote, deleted);
    expect(conflicted.conflicts, 1);
    final again = mergeSnapshots(repo.crypto, plan.snapshot, plan.snapshot);
    expect(again.conflicts, 0);
    expect(again.snapshot.items.length, 6);
  });
  test('stale import plans cannot overwrite intervening writes', () async {
    final f = await makeTestVault();
    addTearDown(f.dispose);
    final repo = f.controller.repository!;
    final generation = repo.generation;
    final snapshot = repo.snapshot();
    repo.save(repo.items.first.copy(title: 'newer-edit'));
    expect(
      () => repo.applySnapshot(snapshot, expectedGeneration: generation),
      throwsException,
    );
    expect(repo.items.first.title, 'newer-edit');
  });
  test(
    'sync conditional creation and updates; 412 never reports success',
    () async {
      final f = await makeTestVault();
      addTearDown(f.dispose);
      final http = DavHttp();
      final sync = SyncService(BackupService(f.controller.crypto), http: http);
      addTearDown(sync.close);
      await sync.push(
        'https://example.invalid/vault',
        'test',
        'fixture',
        Uint8List(0),
        null,
      );
      expect(http.sentHeaders!['If-None-Match'], '*');
      http.status = 204;
      await sync.push(
        'https://example.invalid/vault',
        'test',
        'fixture',
        Uint8List(0),
        '"v1"',
      );
      expect(http.sentHeaders!['If-Match'], '"v1"');
      http.status = 412;
      await expectLater(
        sync.push(
          'https://example.invalid/vault',
          'test',
          'fixture',
          Uint8List(0),
          '"v1"',
        ),
        throwsA(isA<ServiceFailure>()),
      );
    },
  );
  test(
    'master password change preserves data and revokes biometric wrapper',
    () async {
      final f = await makeTestVault();
      addTearDown(f.dispose);
      final c = f.controller;
      await c.enableBiometric();
      await c.changePassword(testPassword, 'FICTIONAL-new-master-passphrase');
      expect(c.biometricEnabled, isFalse);
      c.lock();
      await c.unlock(testPassword);
      expect(c.status, VaultStatus.locked);
      await c.unlock('FICTIONAL-new-master-passphrase');
      expect(c.repository!.items.length, 5);
    },
  );
}
