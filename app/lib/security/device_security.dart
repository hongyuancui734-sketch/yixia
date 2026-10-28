import 'package:flutter/services.dart';

import 'failure.dart';

abstract interface class DeviceSecurity {
  Future<String> storageDirectory();
  Future<Map<String, dynamic>> wrap(
    String alias,
    Uint8List bytes, {
    bool biometric = false,
  });
  Future<Uint8List> unwrap(
    String alias,
    Map<String, dynamic> envelope, {
    bool biometric = false,
  });
  Future<bool> biometricAvailable();
  Future<void> deleteKey(String alias);
  Future<void> protectScreen(bool enabled);
  Future<void> cancelAuthentication();
}

class AndroidDeviceSecurity implements DeviceSecurity {
  static const channel = MethodChannel('com.yixia.yixia/security');
  Future<T?> _invoke<T>(String name, [Map<String, dynamic>? args]) async {
    try {
      return await channel.invokeMethod<T>(name, args);
    } on PlatformException catch (e) {
      throw VaultFailure(switch (e.code) {
        'cancelled' => FailureCode.cancelled,
        'unavailable' => FailureCode.biometricUnavailable,
        'biometric_key' => FailureCode.biometricKey,
        'biometric_invalidated' => FailureCode.biometricInvalidated,
        'busy' => FailureCode.busy,
        _ => FailureCode.deviceKey,
      });
    } on MissingPluginException {
      throw const VaultFailure(FailureCode.unsupported);
    }
  }

  @override
  Future<String> storageDirectory() async =>
      (await _invoke<String>('directory'))!;
  @override
  Future<Map<String, dynamic>> wrap(
    String alias,
    Uint8List bytes, {
    bool biometric = false,
  }) async => Map<String, dynamic>.from(
    (await _invoke<Map>('wrap', {
      'alias': alias,
      'data': bytes,
      'biometric': biometric,
    }))!,
  );
  @override
  Future<Uint8List> unwrap(
    String alias,
    Map<String, dynamic> envelope, {
    bool biometric = false,
  }) async {
    final result = (await _invoke<Uint8List>('unwrap', {
      'alias': alias,
      'envelope': envelope,
      'biometric': biometric,
    }))!;
    // Flutter engine message buffers are read-only. Own the bytes before callers
    // clear them; the engine-owned source is released when this method returns.
    return Uint8List.fromList(result);
  }

  @override
  Future<bool> biometricAvailable() async =>
      (await _invoke<bool>('biometricAvailable')) ?? false;
  @override
  Future<void> deleteKey(String alias) =>
      _invoke<void>('deleteKey', {'alias': alias});
  @override
  Future<void> protectScreen(bool enabled) =>
      _invoke<void>('protectScreen', {'enabled': enabled});
  @override
  Future<void> cancelAuthentication() => _invoke<void>('cancelAuthentication');
}
