import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:sodium/sodium_sumo.dart';
import 'package:yixia/application/vault_controller.dart';
import 'package:yixia/security/device_security.dart';
import 'package:yixia/security/failure.dart';
import 'package:yixia/security/vault_crypto.dart';
import 'package:yixia/storage/key_store.dart';
import 'package:yixia/storage/vault_database.dart';

import 'sample_items.dart';

const testPassword = 'FICTIONAL-TEST-master-passphrase';
final _crypto = VaultCrypto.initialize();

/// A test double for the device boundary only. Real libsodium and real SQLite
/// run in all repository tests; these tests do not claim Android Keystore coverage.
class TestDevice implements DeviceSecurity {
  TestDevice(this.directory, this.crypto);
  final String directory;
  final VaultCrypto crypto;
  final Map<String, SecureKey> keys = {};
  bool supported = true, protected = true, cancelNext = false;
  Completer<void>? delay;
  @override
  Future<String> storageDirectory() async => directory;
  @override
  Future<Map<String, dynamic>> wrap(
    String alias,
    Uint8List bytes, {
    bool biometric = false,
  }) async {
    if (biometric && !supported) {
      throw const VaultFailure(FailureCode.biometricUnavailable);
    }
    if (biometric && cancelNext) {
      cancelNext = false;
      throw const VaultFailure(FailureCode.cancelled);
    }
    final key = keys.putIfAbsent(alias, crypto.newKey);
    return crypto.seal(bytes, key, alias).toJson();
  }

  @override
  Future<Uint8List> unwrap(
    String alias,
    Map<String, dynamic> envelope, {
    bool biometric = false,
  }) async {
    if (delay != null) await delay!.future;
    if (biometric && cancelNext) {
      cancelNext = false;
      throw const VaultFailure(FailureCode.cancelled);
    }
    final key = keys[alias];
    if (key == null) {
      throw VaultFailure(
        biometric ? FailureCode.biometricInvalidated : FailureCode.deviceKey,
      );
    }
    return crypto.open(CipherBlob.fromJson(envelope), key, alias);
  }

  @override
  Future<bool> biometricAvailable() async => supported;
  @override
  Future<void> deleteKey(String alias) async => keys.remove(alias)?.dispose();
  @override
  Future<void> protectScreen(bool enabled) async {
    protected = enabled;
  }

  @override
  Future<void> cancelAuthentication() async {}
  void dispose() {
    for (final key in keys.values) {
      key.dispose();
    }
    keys.clear();
  }
}

class TestVault {
  TestVault(this.directory, this.device, this.controller);
  final Directory directory;
  final TestDevice device;
  VaultController controller;
  Future<void> restart({bool unlock = true}) async {
    final crypto = controller.crypto;
    controller.dispose();
    controller = VaultController(
      KeyStore(directory.path, crypto, device),
      device,
      crypto,
    );
    await controller.initialize();
    if (unlock) await controller.unlock(testPassword);
  }

  void dispose() {
    controller.dispose();
    device.dispose();
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  }
}

Future<TestVault> makeTestVault({
  bool setup = false,
  bool seeded = true,
  bool locked = false,
}) async {
  final crypto = await _crypto;
  final base = Directory('.test-runs')..createSync();
  final directory = base.createTempSync('vault-');
  final device = TestDevice(directory.path, crypto);
  final controller = VaultController(
    KeyStore(directory.path, crypto, device),
    device,
    crypto,
  );
  final test = TestVault(directory, device, controller);
  await controller.initialize();
  if (!setup) {
    await controller.create(testPassword);
    if (controller.status != VaultStatus.unlocked) {
      throw StateError('Fixture creation failed: ${controller.error?.code}');
    }
    if (seeded) {
      final repo = controller.repository!;
      repo.database.write(
        VaultState(items: sampleItems, settings: repo.settings),
        repo.key,
      );
      controller.lock();
      await controller.unlock(testPassword);
    }
    if (locked) controller.lock();
  }
  return test;
}
