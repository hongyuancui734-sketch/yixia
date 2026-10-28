import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:yixia/application/vault_controller.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/security/device_security.dart';
import 'package:yixia/security/vault_crypto.dart';
import 'package:yixia/storage/key_store.dart';
import 'package:yixia/storage/vault_database.dart';
import 'package:yixia/services/backup_service.dart';
import 'package:yixia/vault_application.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android Keystore, SQLCipher, restart, backup and real Flutter screen',
    (tester) async {
      final device = AndroidDeviceSecurity();
      // API 28/29 AndroidX queries the legacy FingerprintManager; this must not
      // throw a permission error even when no fingerprint is enrolled.
      expect(await device.biometricAvailable(), isA<bool>());
      final crypto = await VaultCrypto.initialize();
      // A fresh subdirectory and random aliases isolate the test from any real vault.
      final directory = Directory(
        '${await device.storageDirectory()}/integration-only-${crypto.newId()}',
      );
      final controller = VaultController(
        KeyStore(directory.path, crypto, device),
        device,
        crypto,
      );
      String? alias;
      try {
        await controller.initialize();
        expect(controller.status, VaultStatus.setup);
        await controller.create('FICTIONAL-ANDROID-TEST-ONLY');
        if (controller.status != VaultStatus.unlocked) {
          // Only synthetic fixture state is touched; emit operation names and exception type.
          // A direct call isolates failures which the production controller intentionally redacts.
          try {
            // ignore: avoid_print
            print('ANDROID_DIAG: password unwrap and KDF');
            final recovered = await controller.keys.passwordKey(
              controller.header!,
              'FICTIONAL-ANDROID-TEST-ONLY',
            );
            // ignore: avoid_print
            print('ANDROID_DIAG: SQLCipher open');
            final db = VaultDatabase.open(
              controller.keys.databasePath,
              crypto,
              controller.header!.id,
              key: recovered,
            );
            // ignore: avoid_print
            print('ANDROID_DIAG: SQLCipher read');
            final state = db.read(recovered);
            // ignore: avoid_print
            print(
              'ANDROID_DIAG: settings types ${state.settings['lockMinutes'].runtimeType}/${state.settings['screenProtection'].runtimeType}',
            );
            db.close();
            recovered.dispose();
            await device.protectScreen(true);
          } catch (error, stack) {
            // ignore: avoid_print
            print('ANDROID_DIAG: ${error.runtimeType}\n$stack');
          }
        }
        expect(controller.status, VaultStatus.unlocked);
        alias = controller.header!.passwordAlias;
        final repository = controller.repository!;
        final id = repository.newId();
        repository.save(
          VaultItem(
            id: id,
            title: '虚构测试账号',
            kind: ItemKind.account,
            fields: const {
              '账号': 'fixture@example.invalid',
              '密码': 'FICTIONAL-ONLY-NOT-REAL',
            },
          ),
        );
        final backup = await BackupService(crypto)
            .encrypt(repository.snapshot(), 'FICTIONAL-BACKUP-PASSPHRASE');
        expect(
          (await BackupService(
            crypto,
          ).decrypt(backup, 'FICTIONAL-BACKUP-PASSPHRASE')).items.single.id,
          id,
        );
        controller.lock();
        await controller.unlock('FICTIONAL-WRONG');
        expect(controller.status, VaultStatus.locked);
        await controller.unlock('FICTIONAL-ANDROID-TEST-ONLY');
        expect(
          controller.repository!.items.single.fields['密码'],
          'FICTIONAL-ONLY-NOT-REAL',
        );
        final raw = File(controller.keys.databasePath).readAsBytesSync();
        expect(
          utf8
              .decode(raw, allowMalformed: true)
              .contains('FICTIONAL-ONLY-NOT-REAL'),
          isFalse,
        );
        expect(
          utf8
              .decode(raw.take(16).toList(), allowMalformed: true)
              .startsWith('SQLite format'),
          isFalse,
        );
        await tester.pumpWidget(VaultApplication(controller: controller));
        await tester.pumpAndSettle();
        expect(find.text('把重要的事，\n安心放在这里。'), findsOneWidget);
        controller.lock();
        await tester.pumpAndSettle();
        expect(find.text('主密码解锁'), findsOneWidget);
      } finally {
        controller.dispose();
        if (alias != null) await device.deleteKey(alias);
        if (directory.existsSync()) directory.deleteSync(recursive: true);
        await device.protectScreen(true);
      }
    },
  );
}
