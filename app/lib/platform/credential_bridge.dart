import 'package:flutter/services.dart';

/// Only the native CM Activity can supply a request. No credentials flow through
/// share/deep-link pending queues or Autofill outcome/learning receipts.
abstract final class CredentialBridge {
  static const channel = MethodChannel('com.yixia.yixia/credentials');
  static Future<void> acquire() async {
    try {
      await channel.invokeMethod<void>('acquire');
    } on MissingPluginException {
      // Non-Android hosts do not have multiple native vault activities.
    }
  }

  static Future<Map<String, dynamic>?> pending() async {
    try {
      final value = await channel.invokeMapMethod<String, dynamic>('pending');
      if (value == null) return null;
      if (!{'enumerate', 'create', 'get'}.contains(value['mode']) ||
          value['options'] is! List ||
          (value['options'] as List).isEmpty) {
        throw const FormatException('credential_request');
      }
      return value;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<Map<String, dynamic>> status() async {
    try {
      return await channel.invokeMapMethod<String, dynamic>('status') ?? {};
    } on MissingPluginException {
      return {'supported': false, 'enabled': false};
    }
  }

  static Future<void> settings() => channel.invokeMethod('settings');
  static Future<void> cancel() => channel.invokeMethod('cancel');
  static Future<void> enumerate(List<Map<String, String>> entries) =>
      channel.invokeMethod('enumerate', {'entries': entries});
  static Future<Map<String, dynamic>> prepare([
    Map<String, dynamic>? record,
  ]) async => Map<String, dynamic>.from(
    (await channel.invokeMapMethod<String, dynamic>('prepare', {
      'record': ?record,
    }))!,
  );
  static Future<void> complete({String? username, String? password}) => channel
      .invokeMethod('complete', {'username': ?username, 'password': ?password});
}
