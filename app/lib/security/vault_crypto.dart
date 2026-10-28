import 'dart:convert';
import 'dart:typed_data';

import 'package:sodium/sodium_sumo.dart';

import 'failure.dart';

class CipherBlob {
  const CipherBlob(this.nonce, this.ciphertext);
  final Uint8List nonce, ciphertext;
  Map<String, dynamic> toJson() => {
    'nonce': base64Encode(nonce),
    'ciphertext': base64Encode(ciphertext),
  };
  factory CipherBlob.fromJson(Map<String, dynamic> json) {
    try {
      final nonce = base64Decode(json['nonce'] as String);
      final ciphertext = base64Decode(json['ciphertext'] as String);
      if (nonce.length != 24 ||
          ciphertext.length < 16 ||
          ciphertext.length > 16777216) {
        throw const VaultFailure(FailureCode.corrupt);
      }
      return CipherBlob(nonce, ciphertext);
    } on VaultFailure {
      rethrow;
    } catch (_) {
      throw const VaultFailure(FailureCode.corrupt);
    }
  }
}

class VaultCrypto {
  VaultCrypto(this.sodium);
  final SodiumSumo sodium;
  static const memory = 64 * 1024 * 1024;
  static const operations = 3;

  static Future<VaultCrypto> initialize() async =>
      VaultCrypto(await SodiumSumoInit.init());
  SecureKey newKey() => sodium.crypto.aeadXChaCha20Poly1305IETF.keygen();
  Uint8List random(int size) => sodium.randombytes.buf(size);
  String newId() =>
      random(16).map((v) => v.toRadixString(16).padLeft(2, '0')).join();

  static void validatePassword(String password) {
    if (password.trim().isEmpty ||
        password.runes.length < 12 ||
        utf8.encode(password).length > 1024) {
      throw const VaultFailure(FailureCode.passwordPolicy);
    }
  }

  Future<SecureKey> derive(String password, Uint8List salt) async {
    if (salt.length != 16 || utf8.encode(password).length > 1024) {
      throw const VaultFailure(FailureCode.corrupt);
    }
    final sodium = this.sodium;
    final bytes = Uint8List.fromList(utf8.encode(password));
    final secret = sodium.secureCopy(bytes);
    bytes.fillRange(0, bytes.length, 0);
    try {
      return await sodium.runIsolated((keys, pairs) {
        return keys.single.runUnlockedSync(
          (raw) => sodium.crypto.pwhash.callRaw(
            outLen: 32,
            password: raw.buffer.asInt8List(raw.offsetInBytes, raw.length),
            salt: salt,
            opsLimit: operations,
            memLimit: memory,
            alg: CryptoPwhashAlgorithm.argon2id13,
          ),
        );
      }, secureKeys: [secret]);
    } finally {
      secret.dispose();
    }
  }

  CipherBlob seal(Uint8List bytes, SecureKey key, String context) {
    final nonce = random(24);
    return CipherBlob(
      nonce,
      sodium.crypto.aeadXChaCha20Poly1305IETF.encrypt(
        message: bytes,
        nonce: nonce,
        key: key,
        additionalData: Uint8List.fromList(utf8.encode(context)),
      ),
    );
  }

  Uint8List open(CipherBlob blob, SecureKey key, String context) {
    try {
      return sodium.crypto.aeadXChaCha20Poly1305IETF.decrypt(
        cipherText: blob.ciphertext,
        nonce: blob.nonce,
        key: key,
        additionalData: Uint8List.fromList(utf8.encode(context)),
      );
    } catch (_) {
      throw const VaultFailure(FailureCode.corrupt);
    }
  }

  CipherBlob sealJson(Object value, SecureKey key, String context) {
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(value)));
    try {
      return seal(bytes, key, context);
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
  }

  Map<String, dynamic> openJson(
    CipherBlob blob,
    SecureKey key,
    String context,
  ) {
    final bytes = open(blob, key, context);
    try {
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const VaultFailure(FailureCode.corrupt);
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
  }
}
