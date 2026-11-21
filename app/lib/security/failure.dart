import '../localization.dart';

import 'package:flutter/foundation.dart';

enum FailureCode {
  locked,
  wrongPassword,
  corrupt,
  unsupported,
  deviceKey,
  biometricUnavailable,
  biometricKey,
  biometricInvalidated,
  cancelled,
  busy,
  storage,
  passwordPolicy,
  interrupted,
}

class VaultFailure implements Exception {
  const VaultFailure(this.code);
  final FailureCode code;
  String get message => switch (code) {
    FailureCode.locked => copy.failureLocked,
    FailureCode.wrongPassword => copy.failureWrongPassword,
    FailureCode.corrupt => copy.failureCorrupt,
    FailureCode.unsupported => copy.failureUnsupported,
    FailureCode.deviceKey => copy.failureDeviceKey,
    FailureCode.biometricUnavailable => copy.failureBiometricUnavailable,
    FailureCode.biometricKey => copy.failureBiometricKey,
    FailureCode.biometricInvalidated => copy.failureBiometricInvalidated,
    FailureCode.cancelled => copy.failureCancelled,
    FailureCode.busy => copy.failureBusy,
    FailureCode.storage => copy.failureStorage,
    FailureCode.passwordPolicy => copy.failurePasswordPolicy,
    FailureCode.interrupted => copy.failureInterrupted,
  };
  @override
  String toString() => 'VaultFailure(${code.name})';
}

enum SecurityEvent {
  initialized,
  unlocked,
  locked,
  operationFailed,
  frameworkError,
}

/// An allowlist, not a regex filter: no free-form messages, payloads or exceptions.
abstract final class SafeLog {
  static void record(SecurityEvent event, [FailureCode? code]) {
    debugPrint('security:${event.name}${code == null ? '' : ':${code.name}'}');
  }
}
