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
    FailureCode.locked => '资料库已锁定，请重新解锁。',
    FailureCode.wrongPassword => '主密码不正确，或密钥文件已损坏。原文件未改动。',
    FailureCode.corrupt => '资料库完整性检查失败。已停止读取，原文件保留；请勿卸载应用。',
    FailureCode.unsupported => '资料库格式不受支持。请使用兼容版本，原文件未改动。',
    FailureCode.deviceKey => 'Android 设备密钥不可用。请勿卸载或清除应用数据。',
    FailureCode.biometricUnavailable => '当前设备未配置可用的强生物识别，请使用主密码。',
    FailureCode.biometricKey => '生物识别密钥暂不可用，请重试或使用主密码。已有资料不受影响。',
    FailureCode.biometricInvalidated => '生物识别已失效，请用主密码解锁后在设置中关闭并重新开启。已有资料不受影响。',
    FailureCode.cancelled => '生物识别已取消，请使用主密码或重试。',
    FailureCode.busy => '正在处理，请稍候。',
    FailureCode.storage => '本地读写失败，请检查可用空间后重试。原资料未被重置。',
    FailureCode.passwordPolicy => '主密码至少 12 个字符，且 UTF-8 编码不超过 1024 字节。',
    FailureCode.interrupted => '发现中断的初始化文件。为保护数据，已停止自动创建资料库。',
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
