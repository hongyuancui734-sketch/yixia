import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/platform/platform_bridge.dart';
import 'package:yixia/security/device_security.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const codec = StandardMethodCodec();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void reply(String channel, Object value) {
    messenger.setMockMessageHandler(
      channel,
      (_) async => codec.encodeSuccessEnvelope(value).asUnmodifiableView(),
    );
    addTearDown(() => messenger.setMockMessageHandler(channel, null));
  }

  test(
    'Keystore replies become owned mutable buffers for secure clearing',
    () async {
      reply(AndroidDeviceSecurity.channel.name, Uint8List.fromList([1, 2, 3]));
      final bytes = await AndroidDeviceSecurity().unwrap('synthetic', {});
      expect(bytes, [1, 2, 3]);
      bytes.fillRange(0, bytes.length, 0);
      expect(bytes, [0, 0, 0]);
    },
  );

  test('imported backup and image replies can be cleared after use', () async {
    reply(PlatformBridge.channel.name, Uint8List.fromList([4, 5]));
    final backup = (await PlatformBridge.loadBackup())!;
    backup.fillRange(0, backup.length, 0);
    reply(PlatformBridge.channel.name, {
      'type': 'image',
      'bytes': Uint8List.fromList([6, 7]),
    });
    final image = (await PlatformBridge.pending())!['bytes'] as Uint8List;
    image.fillRange(0, image.length, 0);
    expect(image, [0, 0]);
  });
}
