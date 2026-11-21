import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/application/credential_flow.dart';
import 'package:yixia/domain/credentials.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/features/credential_page.dart';
import 'package:yixia/features/detail.dart';
import 'package:yixia/localization.dart';
import 'package:yixia/platform/credential_bridge.dart';
import 'package:yixia/security/failure.dart';
import 'package:yixia/services/backup_service.dart';

import 'support/test_vault.dart';

Map<String, dynamic> fictionalRegistration({String rp = 'fictional.example'}) =>
    {
      'rpId': rp,
      'username': 'FICTIONAL-user',
      'userHandle': base64Url.encode([1, 2, 3]),
      'credentialId': base64Url.encode(List.filled(32, 4)),
      'publicKey': base64Url.encode(List.filled(91, 5)),
      'privateKey': base64Url.encode(List.filled(138, 6)),
      'counter': 0,
    };
Map<String, dynamic> option({String type = 'public-key'}) => {
  'id': 'FICTIONAL-option',
  'type': type,
  'rpId': 'fictional.example',
  'origin': 'https://fictional.example',
  'package': 'test.fictional.app',
  'credentialIds': <String>[],
  'username': 'FICTIONAL-user',
  'password': 'FICTIONAL-password',
};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(
    () => messenger.setMockMethodCallHandler(CredentialBridge.channel, null),
  );

  test(
    'bridge preserves native request mode, options and cancellation',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(CredentialBridge.channel, (
        call,
      ) async {
        calls.add(call);
        if (call.method == 'pending') {
          return {
            'mode': 'create',
            'options': [option()],
          };
        }
        if (call.method == 'status') {
          return {'supported': true, 'enabled': true};
        }
        return null;
      });
      expect((await CredentialBridge.pending())!['mode'], 'create');
      expect((await CredentialBridge.status())['enabled'], true);
      await CredentialBridge.acquire();
      await CredentialBridge.settings();
      await CredentialBridge.cancel();
      expect(calls.map((c) => c.method), [
        'pending',
        'status',
        'acquire',
        'settings',
        'cancel',
      ]);
    },
  );
  test('bridge rejects malformed request before routing', () async {
    messenger.setMockMethodCallHandler(
      CredentialBridge.channel,
      (_) async => {'mode': 'share', 'options': []},
    );
    expect(CredentialBridge.pending(), throwsFormatException);
  });
  test('passkey RP index, persistence, secrets exclusion, trash and recovery share vault pipeline', () async {
    final f = await makeTestVault(seeded: false);
    addTearDown(f.dispose);
    var repo = f.controller.repository!;
    final item = PasskeyRecord.fromPlatform(
      repo.newId(),
      fictionalRegistration(),
      DateTime.utc(2026, 11, 21),
    );
    repo.createPasskey(item);
    expect(repo.passkeys('fictional.example').single.id, item.id);
    expect(repo.passkeys('other.example'), isEmpty);
    expect(repo.passkeys('fictional.example', allowedIds: ['other']), isEmpty);
    for (final key in PasskeyFields.secrets) {
      expect(item.isSensitive(key), true);
      expect(item.fieldSpec(key)!.copyable, false);
      expect(item.searchTerms, isNot(contains(item.fields[key])));
    }
    await f.restart();
    repo = f.controller.repository!;
    expect(repo.passkeys('fictional.example').single.fields, item.fields);
    expect(repo.snapshot().items.single.template, 'passkey');
    repo.delete(item.id);
    expect(repo.passkeys('fictional.example'), isEmpty);
    expect(repo.snapshot().deleted.containsKey(item.id), true);
    expect(repo.trashItems.single.fields, item.fields);
    final restored = repo.restoreTrash(item.id);
    expect(repo.passkeys('fictional.example').single.id, restored.id);
    repo.delete(restored.id);
    repo.emptyTrash();
    expect(repo.trashItems, isEmpty);
  });
  test('counter is monotonic, stale selection rejected and generic edits cannot replace key', () async {
    final f = await makeTestVault(seeded: false);
    addTearDown(f.dispose);
    final repo = f.controller.repository!;
    final item = PasskeyRecord.fromPlatform(
      repo.newId(),
      fictionalRegistration(),
      DateTime.utc(2026),
    );
    repo.createPasskey(item);
    repo.advancePasskeyCounter(item.id, 0, 1);
    expect(PasskeyRecord(repo.byId(item.id)).counter, 1);
    expect(
      () => repo.advancePasskeyCounter(item.id, 0, 1),
      throwsA(isA<VaultFailure>()),
    );
    expect(
      () => repo.advancePasskeyCounter(item.id, 1, 0),
      throwsA(isA<VaultFailure>()),
    );
    expect(() => repo.save(item), throwsA(isA<VaultFailure>()));
    expect(() => repo.createPasskey(item), throwsA(isA<VaultFailure>()));
    repo.favorite(item.id);
    expect(repo.byId(item.id).favorite, true);
    f.controller.lock();
    expect(
      () => repo.passkeys('fictional.example'),
      throwsA(isA<VaultFailure>()),
    );
  });
  test('sync keeps observed counter and deduplicates conflict credential discovery', () async {
    final f = await makeTestVault(seeded: false);
    addTearDown(f.dispose);
    final repo = f.controller.repository!;
    final item = PasskeyRecord.fromPlatform(
      repo.newId(),
      fictionalRegistration(),
      DateTime.utc(2026),
    );
    repo.createPasskey(item);
    repo.advancePasskeyCounter(item.id, 0, 1);
    expect(repo.history(item.id), isEmpty);
    final stale = repo.byId(item.id).copy(fields: item.fields);
    repo.applySnapshot(
      VaultSnapshot(
        items: [
          stale,
          VaultItem.fromJson({...stale.toJson(), 'id': repo.newId()}),
        ],
        histories: const {},
        deleted: const {},
      ),
      expectedGeneration: repo.generation,
    );
    expect(
      repo.items,
      hasLength(2),
    ); // Existing conflict-copy semantics are preserved.
    expect(repo.items.map((i) => PasskeyRecord(i).counter), everyElement(1));
    expect(repo.passkeys('fictional.example'), hasLength(1));
  });
  test('password candidates require website or package match and allowed username, never passkeys', () async {
    final account = VaultItem(
      id: '1' * 32,
      title: 'FICTIONAL',
      kind: ItemKind.account,
      template: 'web_account',
      fields: {
        '账号': 'FICTIONAL-user',
        '密码': 'FICTIONAL-password',
        '网站': 'https://fictional.example',
        '应用包名': 'test.fictional.app',
      },
    );
    expect(
      credentialPasswords([account], option(type: 'password'), []),
      hasLength(1),
    );
    expect(
      credentialPasswords(
        [account],
        {...option(type: 'password'), 'origin': 'https://other.example'},
        [],
      ),
      isEmpty,
    );
    expect(
      credentialPasswords(
        [account],
        {
          ...option(type: 'password'),
          'allowedUsers': ['other'],
        },
        [],
      ),
      isEmpty,
    );
    expect(
      credentialPasswords(
        [account],
        {...option(type: 'password'), 'origin': null},
        [],
      ),
      hasLength(1),
    );
    expect(
      credentialPasswords(
        [account],
        {...option(type: 'password'), 'origin': null, 'package': 'test.wrong'},
        [],
      ),
      isEmpty,
    );
    final passkey = PasskeyRecord.fromPlatform(
      '2' * 32,
      fictionalRegistration(),
      DateTime.utc(2026),
    );
    expect(
      credentialPasswords([passkey], option(type: 'password'), []),
      isEmpty,
    );
  });
  test(
    'CM password save uses canonical template and never learns associations',
    () async {
      final f = await makeTestVault(seeded: false);
      addTearDown(f.dispose);
      final repo = f.controller.repository!;
      var complete = 0;
      messenger.setMockMethodCallHandler(CredentialBridge.channel, (
        call,
      ) async {
        if (call.method == 'complete') {
          expect(repo.items, hasLength(1));
          complete++;
        }
        return null;
      });
      final flow = CredentialFlow(repo, {
        'mode': 'create',
        'options': [option(type: 'password')],
      });
      final draft = flow.passwordDraft();
      expect(draft.fields['账号'], 'FICTIONAL-user');
      expect(draft.fields['应用包名'], 'test.fictional.app');
      await flow.savePassword(draft);
      expect(complete, 1);
      expect(repo.autofillAssociations, isEmpty);
    },
  );
  test(
    'CM registration persists complete key record before responding to system',
    () async {
      final f = await makeTestVault(seeded: false);
      addTearDown(f.dispose);
      final repo = f.controller.repository!;
      var returned = false;
      messenger.setMockMethodCallHandler(CredentialBridge.channel, (
        call,
      ) async {
        if (call.method == 'prepare') return fictionalRegistration();
        if (call.method == 'complete') {
          expect(repo.passkeys('fictional.example'), hasLength(1));
          returned = true;
        }
        return null;
      });
      await CredentialFlow(repo, {
        'mode': 'create',
        'options': [option()],
      }).createPasskey();
      expect(returned, true);
    },
  );
  test('assertion commits counter before delivery without Autofill confirmation or learning', () async {
    final f = await makeTestVault(seeded: false);
    addTearDown(f.dispose);
    final repo = f.controller.repository!;
    final item = PasskeyRecord.fromPlatform(
      repo.newId(),
      fictionalRegistration(),
      DateTime.utc(2026),
    );
    repo.createPasskey(item);
    final calls = <String>[];
    messenger.setMockMethodCallHandler(CredentialBridge.channel, (call) async {
      calls.add(call.method);
      if (call.method == 'prepare') {
        expect((call.arguments as Map)['record']['rpId'], 'fictional.example');
        return {'counter': 1};
      }
      if (call.method == 'complete') {
        expect(PasskeyRecord(repo.byId(item.id)).counter, 1);
      }
      return null;
    });
    await CredentialFlow(repo, {
      'mode': 'get',
      'itemId': item.id,
      'options': [option()],
    }).select(item);
    expect(calls, ['prepare', 'complete']);
    expect(repo.autofillAssociations, isEmpty);
  });
  test('locking during crypto await prevents commit and response', () async {
    final f = await makeTestVault(seeded: false);
    addTearDown(f.dispose);
    final repo = f.controller.repository!;
    var complete = false;
    messenger.setMockMethodCallHandler(CredentialBridge.channel, (call) async {
      if (call.method == 'prepare') {
        f.controller.lock();
        return fictionalRegistration();
      }
      if (call.method == 'complete') complete = true;
      return null;
    });
    await expectLater(
      CredentialFlow(repo, {
        'mode': 'create',
        'options': [option()],
      }).createPasskey(),
      throwsA(isA<VaultFailure>()),
    );
    expect(complete, false);
  });
  test('discovery exports references only; excludes foreign RP, trash and private material', () async {
    final f = await makeTestVault(seeded: false);
    addTearDown(f.dispose);
    final repo = f.controller.repository!;
    final item = PasskeyRecord.fromPlatform(
      repo.newId(),
      fictionalRegistration(),
      DateTime.utc(2026),
    );
    repo.createPasskey(item);
    messenger.setMockMethodCallHandler(CredentialBridge.channel, (call) async {
      final data = call.arguments as Map;
      expect((data['entries'] as List).single, {
        'optionId': 'FICTIONAL-option',
        'itemId': item.id,
        'username': 'FICTIONAL-user',
      });
      return null;
    });
    await CredentialFlow(repo, {
      'mode': 'enumerate',
      'options': [option()],
    }).enumerate();
  });
  test(
    'excluded credential and changed selected reference never reach prepare',
    () async {
      final f = await makeTestVault(seeded: false);
      addTearDown(f.dispose);
      final repo = f.controller.repository!;
      final item = PasskeyRecord.fromPlatform(
        repo.newId(),
        fictionalRegistration(),
        DateTime.utc(2026),
      );
      repo.createPasskey(item);
      messenger.setMockMethodCallHandler(
        CredentialBridge.channel,
        (_) async => throw StateError('must not call platform'),
      );
      final o = {
        ...option(),
        'credentialIds': [item.fields[PasskeyFields.credentialId]],
      };
      await expectLater(
        CredentialFlow(repo, {
          'mode': 'create',
          'options': [o],
        }).createPasskey(),
        throwsFormatException,
      );
      await expectLater(
        CredentialFlow(repo, {
          'mode': 'get',
          'itemId': 'wrong',
          'options': [option()],
        }).select(item),
        throwsFormatException,
      );
    },
  );
  testWidgets(
    'passkey details expose only account, site and creation time, retaining delete',
    (tester) async {
      final f = (await tester.runAsync(() => makeTestVault(seeded: false)))!;
      addTearDown(f.dispose);
      final repo = f.controller.repository!;
      final item = PasskeyRecord.fromPlatform(
        repo.newId(),
        fictionalRegistration(),
        DateTime.utc(2026),
      );
      repo.createPasskey(item);
      await tester.pumpWidget(
        MaterialApp(
          locale: AppLocalization.locale,
          localizationsDelegates: AppLocalization.localizationsDelegates,
          supportedLocales: AppLocalization.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: DetailPage(
                vault: repo,
                id: item.id,
                edit: () {},
                back: () {},
                history: () {},
                createRelated: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(copy.detailEdit), findsNothing);
      expect(find.text(copy.detailDuplicate), findsNothing);
      expect(find.text('私钥'), findsNothing);
      expect(find.text(item.fields[PasskeyFields.privateKey]!), findsNothing);
      expect(find.text(copy.detailDelete), findsOneWidget);
    },
  );
  testWidgets(
    'credential creation screen is explicit and cancel does not write',
    (tester) async {
      final f = (await tester.runAsync(() => makeTestVault(seeded: false)))!;
      addTearDown(f.dispose);
      final repo = f.controller.repository!;
      var cancelled = false;
      messenger.setMockMethodCallHandler(CredentialBridge.channel, (
        call,
      ) async {
        if (call.method == 'cancel') cancelled = true;
        return null;
      });
      await tester.pumpWidget(
        MaterialApp(
          home: CredentialPage(
            vault: repo,
            request: {
              'mode': 'create',
              'options': [option()],
            },
          ),
        ),
      );
      expect(find.text(copy.credentialCreatePasskey), findsNWidgets(2));
      await tester.tap(find.text(copy.commonCancel));
      await tester.pump();
      expect(cancelled, true);
      expect(repo.items, isEmpty);
    },
  );
}
