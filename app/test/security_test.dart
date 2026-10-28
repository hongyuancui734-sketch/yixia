import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/security/secure_clipboard.dart';

import 'support/test_vault.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('error logs contain only allowlisted event codes, never attempted passwords', () async {
    final fixture = await makeTestVault(locked: true);
    addTearDown(fixture.dispose);
    final original = debugPrint;
    final lines = <String>[];
    debugPrint = (String? message, {int? wrapWidth}) {
      lines.add(message ?? '');
    };
    addTearDown(() => debugPrint = original);
    await fixture.controller.unlock('FICTIONAL-SHOULD-NEVER-APPEAR-IN-LOGS');
    expect(lines, contains('security:operationFailed:wrongPassword'));
    expect(lines.join().contains('FICTIONAL'), isFalse);
    expect(
      lines.every((s) => RegExp(r'^security:[a-zA-Z:]+$').hasMatch(s)),
      isTrue,
    );
  });

  test(
    'lock clears a pending clipboard write but preserves another app value',
    () async {
      String value = '';
      final writeStarted = Completer<void>(), releaseWrite = Completer<void>();
      var delay = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              if (delay) {
                delay = false;
                writeStarted.complete();
                await releaseWrite.future;
              }
              value = (call.arguments as Map)['text'] as String;
              return null;
            }
            if (call.method == 'Clipboard.getData') return {'text': value};
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final copy = SecureClipboard.copy('FICTIONAL-CLIPBOARD-VALUE');
      await writeStarted.future;
      await SecureClipboard.clear();
      releaseWrite.complete();
      await copy;
      expect(value, isEmpty);
      await SecureClipboard.copy('FICTIONAL-CLIPBOARD-VALUE');
      value = 'another-app-fixture';
      await SecureClipboard.clear();
      expect(value, 'another-app-fixture');
    },
  );
}
