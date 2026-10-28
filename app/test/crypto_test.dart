import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/security/failure.dart';
import 'package:yixia/security/vault_crypto.dart';

void main() {
  late VaultCrypto crypto;
  setUpAll(() async => crypto = await VaultCrypto.initialize());
  test(
    'native libsodium AEAD authenticates data and context; fresh nonces',
    () {
      final key = crypto.newKey();
      addTearDown(key.dispose);
      final bytes = Uint8List.fromList(utf8.encode('FICTIONAL-TEST-PAYLOAD'));
      final first = crypto.seal(bytes, key, 'v1:record:1');
      expect(crypto.open(first, key, 'v1:record:1'), bytes);
      expect(first.nonce, isNot(crypto.seal(bytes, key, 'v1:record:1').nonce));
      expect(
        () => crypto.open(first, key, 'v1:record:2'),
        throwsA(isA<VaultFailure>()),
      );
      first.ciphertext[0] ^= 1;
      expect(
        () => crypto.open(first, key, 'v1:record:1'),
        throwsA(isA<VaultFailure>()),
      );
    },
  );
  test(
    'Argon2id production parameters reproduce keys and reject wrong password',
    () async {
      final salt = crypto.random(16);
      final first = await crypto.derive('FICTIONAL-TEST-password', salt);
      final second = await crypto.derive('FICTIONAL-TEST-password', salt);
      final wrong = await crypto.derive('FICTIONAL-TEST-wrong', salt);
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      addTearDown(wrong.dispose);
      final box = crypto.sealJson({'fixture': true}, first, 'test');
      expect(crypto.openJson(box, second, 'test')['fixture'], isTrue);
      expect(
        () => crypto.openJson(box, wrong, 'test'),
        throwsA(isA<VaultFailure>()),
      );
    },
  );
}
