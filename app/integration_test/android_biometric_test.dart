import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:yixia/application/vault_controller.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/security/device_security.dart';
import 'package:yixia/security/failure.dart';
import 'package:yixia/security/vault_crypto.dart';
import 'package:yixia/storage/key_store.dart';
import 'package:yixia/vault_application.dart';

/// Run only on a test device with a strong biometric enrolled. Authenticate each
/// system prompt (an emulator can use `adb -s DEVICE emu finger touch 1`). This
/// deliberately fails, rather than skips, if no usable biometric is configured.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('real authenticated Keystore wrap, unwrap and password recovery', (
    tester,
  ) async {
    final device = AndroidDeviceSecurity();
    expect(
      await device.biometricAvailable(),
      isTrue,
      reason: 'Enroll a strong biometric on the dedicated test device first.',
    );
    final crypto = await VaultCrypto.initialize();
    final directory = Directory(
      '${await device.storageDirectory()}/biometric-test-${crypto.newId()}',
    );
    final controller = VaultController(
      KeyStore(directory.path, crypto, device),
      device,
      crypto,
    );
    final aliases = <String>{};
    try {
      await controller.initialize();
      await controller.create('FICTIONAL-BIOMETRIC-TEST-ONLY');
      expect(controller.status, VaultStatus.unlocked);
      aliases.add(controller.header!.passwordAlias);
      final originalPasswordBox = controller.header!.passwordBox;
      controller.repository!.save(
        VaultItem(
          id: controller.repository!.newId(),
          title: '虚构生物识别回归资料',
          kind: ItemKind.note,
          fields: const {'内容': 'FICTIONAL-BIOMETRIC-DATA'},
        ),
      );
      await tester.pumpWidget(VaultApplication(controller: controller));
      await tester.pumpAndSettle();
      await controller.enableBiometric().timeout(const Duration(minutes: 2));
      aliases.add(controller.header!.biometricAlias!);
      expect(controller.biometricEnabled, isTrue);
      expect(controller.header!.passwordBox, originalPasswordBox);
      controller.lock();
      await tester.pumpAndSettle();
      await controller.unlockBiometric().timeout(const Duration(minutes: 2));
      expect(controller.status, VaultStatus.unlocked);
      expect(
        controller.repository!.items.single.fields['内容'],
        'FICTIONAL-BIOMETRIC-DATA',
      );
      // A missing/revoked biometric key must never regenerate a password key or
      // discard data. Password unlock and re-enrollment repair only the wrapper.
      await device.deleteKey(controller.header!.biometricAlias!);
      controller.lock();
      await controller.unlockBiometric();
      expect(controller.error?.code, FailureCode.biometricInvalidated);
      await controller.unlock('FICTIONAL-BIOMETRIC-TEST-ONLY');
      expect(controller.status, VaultStatus.unlocked);
      await controller.disableBiometric();
      await controller.enableBiometric().timeout(const Duration(minutes: 2));
      aliases.add(controller.header!.biometricAlias!);
      controller.lock();
      await controller.unlockBiometric().timeout(const Duration(minutes: 2));
      expect(controller.status, VaultStatus.unlocked);
      expect(controller.header!.passwordBox, originalPasswordBox);
      expect(
        controller.repository!.items.single.fields['内容'],
        'FICTIONAL-BIOMETRIC-DATA',
      );
    } finally {
      if (controller.header?.biometricAlias case final String alias) {
        aliases.add(alias);
      }
      controller.dispose();
      for (final alias in aliases) {
        await device.deleteKey(alias);
      }
      if (directory.existsSync()) directory.deleteSync(recursive: true);
    }
  });
}
