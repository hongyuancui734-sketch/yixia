import 'package:flutter/services.dart';

abstract final class PlatformBridge {
  static const channel = MethodChannel('com.yixia.yixia/integration');
  static Future<Map<String, dynamic>?> pending() async {
    try {
      final data = await channel.invokeMapMethod<String, dynamic>(
        'consumePending',
      );
      if (data == null) return null;
      final bytes = data['bytes'];
      return {
        ...data,
        if (bytes is Uint8List) 'bytes': Uint8List.fromList(bytes),
      };
    } on MissingPluginException {
      return null;
    }
  }

  static Future<void> pickImage({bool camera = false}) =>
      channel.invokeMethod('pickImage', {'camera': camera});
  static Future<void> exportFile(Uint8List bytes) =>
      channel.invokeMethod('exportFile', {'bytes': bytes});
  static Future<Uint8List?> loadBackup() async {
    final bytes = await channel.invokeMethod<Uint8List>('loadBackup');
    return bytes == null ? null : Uint8List.fromList(bytes);
  }

  static Future<void> importFile() => channel.invokeMethod('importFile');
  static Future<void> autofillSettings() =>
      channel.invokeMethod('autofillSettings');
  static Future<void> shortcuts() => channel.invokeMethod('shortcuts');
  static Future<void> notify(String text) =>
      channel.invokeMethod('notify', {'text': text});
  static Future<void> fill(String username, String password) => channel
      .invokeMethod('fill', {'username': username, 'password': password});
  static Future<Map<String, dynamic>> gmailAuthorize(String email) async =>
      Map<String, dynamic>.from(
        (await channel.invokeMapMethod<String, dynamic>('gmailAuthorize', {
          'email': email,
        }))!,
      );
  static Future<void> gmailRevoke(String email) =>
      channel.invokeMethod('gmailRevoke', {'email': email});
}
