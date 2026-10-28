import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

import '../platform/platform_bridge.dart';

abstract final class SecureClipboard {
  static String? _owned;
  static Timer? _timer;
  static int _generation = 0;
  static Future<void> copy(String value) async {
    if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
      await PlatformBridge.channel.invokeMethod<void>('copySecure', {
        'text': value,
      });
      return;
    }
    final generation = _generation;
    _owned = value;
    await Clipboard.setData(ClipboardData(text: value));
    if (generation != _generation) {
      // A lock can happen while the platform clipboard write is in flight.
      if ((await Clipboard.getData(Clipboard.kTextPlain))?.text == value) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
      return;
    }
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 30), () {
      unawaited(clear());
    });
  }

  static Future<void> clear() async {
    if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
      try {
        await PlatformBridge.channel.invokeMethod<void>('clearClipboard');
      } catch (_) {}
      return;
    }
    _generation++;
    _timer?.cancel();
    _timer = null;
    final value = _owned;
    _owned = null;
    if (value == null) return;
    try {
      if ((await Clipboard.getData(Clipboard.kTextPlain))?.text == value) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
    } catch (_) {
      /* Clipboard availability varies while backgrounded. */
    }
  }
}
