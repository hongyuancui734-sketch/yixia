import 'dart:async';
import 'dart:io';

import '../services/backup_service.dart';

import 'package:flutter/foundation.dart';
import 'package:sodium/sodium_sumo.dart';

import '../data/vault_repository.dart';
import '../security/device_security.dart';
import '../security/failure.dart';
import '../security/vault_crypto.dart';
import '../storage/key_store.dart';
import '../storage/vault_database.dart';

enum VaultStatus { loading, setup, locked, unlocked, failure }

class VaultController extends ChangeNotifier {
  VaultController(this.keys, this.device, this.crypto);
  final KeyStore keys;
  final DeviceSecurity device;
  final VaultCrypto crypto;
  VaultStatus status = VaultStatus.loading;
  VaultFailure? error;
  VaultRepository? repository;
  KeyHeader? header;
  bool busy = false, authenticating = false;
  bool _disposed = false;
  int _epoch = 0;
  int failures = 0;
  DateTime? retryAfter;
  Timer? _timer;
  DateTime? _deadline;
  int get lockMinutes => repository?.settings['lockMinutes'] as int? ?? 5;
  bool get screenProtection =>
      repository?.settings['screenProtection'] as bool? ?? true;
  bool get biometricEnabled => header?.biometricAlias != null;

  static Future<VaultController> android() async {
    final device = AndroidDeviceSecurity();
    final crypto = await VaultCrypto.initialize();
    return VaultController(
      KeyStore(await device.storageDirectory(), crypto, device),
      device,
      crypto,
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _failed(Object failure) {
    error = failure is VaultFailure
        ? failure
        : const VaultFailure(FailureCode.storage);
    SafeLog.record(SecurityEvent.operationFailed, error!.code);
  }

  Future<void> initialize() async {
    try {
      await device.protectScreen(true);
      header = keys.exists ? keys.read() : null;
      status = header == null ? VaultStatus.setup : VaultStatus.locked;
      error = null;
    } catch (failure) {
      _failed(failure);
      status = VaultStatus.failure;
    }
    _notify();
  }

  Future<void> create(String password) async {
    if (busy || status != VaultStatus.setup) return;
    busy = true;
    error = null;
    final epoch = _epoch;
    _notify();
    try {
      header = await keys.create(password);
      status = VaultStatus.locked;
      SafeLog.record(SecurityEvent.initialized);
      if (epoch == _epoch) {
        final key = await keys.passwordKey(header!, password);
        await _accept(key, epoch);
      }
    } catch (failure) {
      _failed(failure);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> unlock(String password) async =>
      _unlock(password, biometric: false);
  Future<void> unlockBiometric() async => _unlock('', biometric: true);
  Future<void> _unlock(String password, {required bool biometric}) async {
    if (busy || status != VaultStatus.locked) return;
    if (retryAfter != null && DateTime.now().isBefore(retryAfter!)) {
      error = const VaultFailure(FailureCode.busy);
      _notify();
      return;
    }
    final epoch = _epoch;
    busy = true;
    authenticating = biometric;
    error = null;
    _notify();
    try {
      header = keys.read();
      final key = biometric
          ? await keys.biometricKey(header!)
          : await keys.passwordKey(header!, password);
      await _accept(key, epoch);
      failures = 0;
      retryAfter = null;
    } catch (failure) {
      if (epoch == _epoch) {
        _failed(failure);
        if (error!.code == FailureCode.wrongPassword) {
          failures++;
          if (failures >= 5) {
            retryAfter = DateTime.now().add(const Duration(seconds: 30));
          }
        }
      }
    } finally {
      busy = false;
      authenticating = false;
      _notify();
    }
  }

  Future<void> _accept(SecureKey key, int epoch) async {
    if (epoch != _epoch || _disposed) {
      key.dispose();
      return;
    }
    VaultDatabase? db;
    try {
      db = VaultDatabase.open(keys.databasePath, crypto, header!.id, key: key);
      final state = db.read(key);
      final minutes = state.settings['lockMinutes'];
      if (![1, 5, 15].contains(minutes) ||
          state.settings['screenProtection'] is! bool) {
        throw const VaultFailure(FailureCode.corrupt);
      }
      await device.protectScreen(state.settings['screenProtection'] as bool);
      if (epoch != _epoch || _disposed) {
        db.close();
        key.dispose();
        await device.protectScreen(true).catchError((Object _) {});
        return;
      }
      repository = VaultRepository(db, crypto, key, state);
      status = VaultStatus.unlocked;
      error = null;
      touch();
      SafeLog.record(SecurityEvent.unlocked);
    } catch (_) {
      db?.close();
      key.dispose();
      rethrow;
    }
  }

  void touch() {
    if (status != VaultStatus.unlocked) return;
    _deadline = DateTime.now().add(Duration(minutes: lockMinutes));
    _timer?.cancel();
    _timer = Timer(Duration(minutes: lockMinutes), lock);
  }

  void checkDeadline() {
    if (_deadline != null && !DateTime.now().isBefore(_deadline!)) lock();
  }

  void lock() {
    if (_disposed) return;
    _epoch++;
    _timer?.cancel();
    _deadline = null;
    repository?.dispose();
    repository = null;
    if (status == VaultStatus.unlocked) status = VaultStatus.locked;
    // Native prompt results and KDF completions from old epochs are discarded.
    unawaited(device.cancelAuthentication().catchError((Object _) {}));
    unawaited(device.protectScreen(true).catchError((Object _) {}));
    SafeLog.record(SecurityEvent.locked);
    _notify();
  }

  Future<void> setScreenProtection(bool enabled) async {
    final epoch = _epoch;
    await device.protectScreen(enabled);
    if (epoch != _epoch || repository == null) {
      await device.protectScreen(true);
      throw const VaultFailure(FailureCode.locked);
    }
    try {
      repository!.updateSettings({'screenProtection': enabled});
    } catch (_) {
      await device.protectScreen(screenProtection);
      rethrow;
    }
    _notify();
  }

  void setLockMinutes(int value) {
    if (![1, 5, 15].contains(value) || repository == null) {
      throw const VaultFailure(FailureCode.locked);
    }
    repository!.updateSettings({'lockMinutes': value});
    touch();
    _notify();
  }

  Future<void> recover(VaultSnapshot snapshot, String newPassword) async {
    if (busy || status == VaultStatus.unlocked) {
      throw const VaultFailure(FailureCode.busy);
    }
    VaultCrypto.validatePassword(newPassword);
    final epoch = _epoch;
    final staging = Directory('${keys.directory}/recover-${crypto.newId()}');
    final stagedKeys = KeyStore(staging.path, crypto, device);
    SecureKey? key;
    VaultDatabase? database;
    busy = true;
    error = null;
    _notify();
    try {
      final next = await stagedKeys.create(newPassword);
      key = await stagedKeys.passwordKey(next, newPassword);
      database = VaultDatabase.open(
        stagedKeys.databasePath,
        crypto,
        next.id,
        key: key,
      );
      database.write(
        VaultState(
          items: snapshot.items,
          histories: snapshot.histories,
          settings: {
            ...snapshot.settings,
            'deleted': snapshot.deleted,
            'lockMinutes': 5,
            'screenProtection': true,
          },
        ),
        key,
      );
      database.close();
      database = null;
      if (epoch != _epoch || _disposed) {
        throw const VaultFailure(FailureCode.locked);
      }
      final active = Directory(keys.active);
      final archive = Directory('${keys.directory}/replaced-${crypto.newId()}');
      final existed = active.existsSync();
      if (existed) active.renameSync(archive.path);
      try {
        Directory(stagedKeys.active).renameSync(active.path);
      } catch (_) {
        if (existed) archive.renameSync(active.path);
        rethrow;
      }
      header = next;
      status = VaultStatus.locked;
      final accepted = key;
      key = null;
      await _accept(accepted, epoch);
    } finally {
      database?.close();
      key?.dispose();
      if (staging.existsSync()) staging.deleteSync(recursive: true);
      busy = false;
      _notify();
    }
  }

  Future<void> changePassword(String oldPassword, String newPassword) async {
    if (busy || repository == null) {
      throw const VaultFailure(FailureCode.locked);
    }
    final epoch = _epoch;
    busy = true;
    _notify();
    try {
      final verified = await keys.passwordKey(header!, oldPassword);
      verified.dispose();
      if (epoch != _epoch || repository == null) {
        throw const VaultFailure(FailureCode.locked);
      }
      final next = await keys.passwordHeader(
        newPassword,
        header!.id,
        repository!.key,
      );
      if (epoch != _epoch || repository == null) {
        throw const VaultFailure(FailureCode.locked);
      }
      keys.write(next);
      final oldAlias = header!.biometricAlias;
      header = next;
      if (oldAlias != null) await device.deleteKey(oldAlias);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> enableBiometric() async {
    if (busy || repository == null) {
      throw const VaultFailure(FailureCode.locked);
    }
    final epoch = _epoch;
    final current = header!;
    final alias = 'yixia.${current.id}.biometric-${crypto.newId()}';
    final bytes = repository!.key.extractBytes();
    busy = true;
    authenticating = true;
    _notify();
    try {
      if (!await device.biometricAvailable()) {
        throw const VaultFailure(FailureCode.biometricUnavailable);
      }
      if (epoch != _epoch || repository == null) {
        throw const VaultFailure(FailureCode.locked);
      }
      final box = await device.wrap(alias, bytes, biometric: true);
      if (epoch != _epoch || repository == null) {
        throw const VaultFailure(FailureCode.locked);
      }
      final next = KeyHeader(
        current.id,
        current.salt,
        current.passwordBox,
        biometricAlias: alias,
        biometricBox: box,
      );
      keys.write(next);
      header = next;
      if (current.biometricAlias != null) {
        await device.deleteKey(current.biometricAlias!);
      }
    } catch (_) {
      if (header?.biometricAlias != alias) {
        try {
          await device.deleteKey(alias);
        } catch (_) {
          /* no logging of platform errors */
        }
      }
      rethrow;
    } finally {
      bytes.fillRange(0, bytes.length, 0);
      busy = false;
      authenticating = false;
      _notify();
    }
  }

  Future<void> disableBiometric() async {
    if (busy || repository == null || header == null) {
      throw const VaultFailure(FailureCode.locked);
    }
    final current = header!;
    // Revoke the native key before changing the envelope, so old copies cannot unlock.
    if (current.biometricAlias != null) {
      await device.deleteKey(current.biometricAlias!);
    }
    final next = KeyHeader(current.id, current.salt, current.passwordBox);
    keys.write(next);
    header = next;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _timer?.cancel();
    repository?.dispose();
    repository = null;
    super.dispose();
  }
}
