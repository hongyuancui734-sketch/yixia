import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sodium/sodium_sumo.dart';

import '../security/device_security.dart';
import '../security/failure.dart';
import '../security/vault_crypto.dart';
import 'vault_database.dart';

class KeyHeader {
  const KeyHeader(
    this.id,
    this.salt,
    this.passwordBox, {
    this.biometricAlias,
    this.biometricBox,
  });
  final String id;
  final Uint8List salt;
  final Map<String, dynamic> passwordBox;
  final String? biometricAlias;
  final Map<String, dynamic>? biometricBox;
  String get passwordAlias => 'yixia.$id.password';
  String get context =>
      'yixia:1:$id:master:argon2id13:${VaultCrypto.operations}:${VaultCrypto.memory}:${base64Encode(salt)}';
  Map<String, dynamic> toJson() => {
    'format': 1,
    'id': id,
    'kdf': {
      'algorithm': 'argon2id13',
      'operations': VaultCrypto.operations,
      'memory': VaultCrypto.memory,
      'salt': base64Encode(salt),
    },
    'passwordBox': passwordBox,
    if (biometricAlias != null)
      'biometric': {'alias': biometricAlias, 'box': biometricBox},
  };

  factory KeyHeader.fromJson(Map<String, dynamic> json) {
    try {
      final kdf = json['kdf'] as Map;
      if (json['format'] != 1 ||
          kdf['algorithm'] != 'argon2id13' ||
          kdf['operations'] != VaultCrypto.operations ||
          kdf['memory'] != VaultCrypto.memory) {
        throw const VaultFailure(FailureCode.unsupported);
      }
      final id = json['id'] as String;
      final salt = base64Decode(kdf['salt'] as String);
      if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(id) || salt.length != 16) {
        throw const VaultFailure(FailureCode.corrupt);
      }
      final bio = json['biometric'] as Map?;
      final alias = bio?['alias'] as String?;
      if (alias != null &&
          !RegExp('^yixia\\.$id\\.biometric-[a-f0-9]{32}\$').hasMatch(alias)) {
        throw const VaultFailure(FailureCode.corrupt);
      }
      return KeyHeader(
        id,
        salt,
        Map<String, dynamic>.from(json['passwordBox'] as Map),
        biometricAlias: alias,
        biometricBox: bio == null
            ? null
            : Map<String, dynamic>.from(bio['box'] as Map),
      );
    } on VaultFailure {
      rethrow;
    } catch (_) {
      throw const VaultFailure(FailureCode.corrupt);
    }
  }
}

class KeyStore {
  KeyStore(this.directory, this.crypto, this.device);
  final String directory;
  final VaultCrypto crypto;
  final DeviceSecurity device;
  String get active => p.join(directory, 'active');
  String get databasePath => p.join(active, 'data', 'vault.sqlite');
  String get headerPath => p.join(active, 'keys', 'key.json');

  bool get exists {
    if (Directory(active).existsSync()) return true;
    if (Directory(p.join(directory, 'initializing')).existsSync() ||
        (Directory(directory).existsSync() &&
            Directory(directory).listSync().whereType<Directory>().any(
              (d) =>
                  p.basename(d.path).startsWith('recover-') ||
                  p.basename(d.path).startsWith('replaced-'),
            ))) {
      throw const VaultFailure(FailureCode.interrupted);
    }
    return false;
  }

  KeyHeader read() {
    try {
      final file = File(headerPath);
      if (!file.existsSync() || file.lengthSync() > 65536) {
        throw const VaultFailure(FailureCode.corrupt);
      }
      return KeyHeader.fromJson(
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
      );
    } on VaultFailure {
      rethrow;
    } catch (_) {
      throw const VaultFailure(FailureCode.corrupt);
    }
  }

  void write(KeyHeader header, {String? path}) {
    final target = path ?? headerPath;
    try {
      final temporary = File('$target.tmp');
      temporary.writeAsStringSync(jsonEncode(header.toJson()), flush: true);
      temporary.renameSync(target);
    } catch (_) {
      throw const VaultFailure(FailureCode.storage);
    }
  }

  Future<KeyHeader> passwordHeader(
    String password,
    String id,
    SecureKey key,
  ) async {
    VaultCrypto.validatePassword(password);
    final salt = crypto.random(16);
    final provisional = KeyHeader(id, salt, const {});
    final bytes = key.extractBytes();
    SecureKey? derived;
    Uint8List? payload;
    try {
      derived = await crypto.derive(password, salt);
      final box = crypto.seal(bytes, derived, provisional.context);
      payload = Uint8List.fromList(utf8.encode(jsonEncode(box.toJson())));
      final deviceBox = await device.wrap(provisional.passwordAlias, payload);
      return KeyHeader(id, salt, deviceBox);
    } finally {
      bytes.fillRange(0, bytes.length, 0);
      payload?.fillRange(0, payload.length, 0);
      derived?.dispose();
    }
  }

  Future<KeyHeader> create(String password) async {
    VaultCrypto.validatePassword(password);
    if (exists) throw const VaultFailure(FailureCode.storage);
    final stage = Directory(p.join(directory, 'initializing'));
    final id = crypto.newId();
    final key = crypto.newKey();
    VaultDatabase? db;
    try {
      Directory(p.join(stage.path, 'keys')).createSync(recursive: true);
      Directory(p.join(stage.path, 'data')).createSync(recursive: true);
      final header = await passwordHeader(password, id, key);
      write(header, path: p.join(stage.path, 'keys', 'key.json'));
      db = VaultDatabase.open(
        p.join(stage.path, 'data', 'vault.sqlite'),
        crypto,
        id,
        key: key,
        create: true,
      );
      db.write(
        const VaultState(
          settings: {'lockMinutes': 5, 'screenProtection': true},
        ),
        key,
      );
      db.close();
      db = null;
      stage.renameSync(active);
      return header;
    } catch (_) {
      db?.close();
      // This stage was created by this call and contains no user records yet.
      if (stage.existsSync()) stage.deleteSync(recursive: true);
      try {
        await device.deleteKey('yixia.$id.password');
      } catch (_) {
        /* no secrets logged */
      }
      rethrow;
    } finally {
      key.dispose();
    }
  }

  Future<SecureKey> passwordKey(KeyHeader header, String password) async {
    if (utf8.encode(password).length > 1024) {
      throw const VaultFailure(FailureCode.wrongPassword);
    }
    final encoded = await device.unwrap(
      header.passwordAlias,
      header.passwordBox,
    );
    CipherBlob box;
    try {
      box = CipherBlob.fromJson(
        jsonDecode(utf8.decode(encoded)) as Map<String, dynamic>,
      );
    } catch (_) {
      throw const VaultFailure(FailureCode.corrupt);
    } finally {
      encoded.fillRange(0, encoded.length, 0);
    }
    final derived = await crypto.derive(password, header.salt);
    try {
      final raw = crypto.open(box, derived, header.context);
      try {
        if (raw.length != 32) throw const VaultFailure(FailureCode.corrupt);
        return crypto.sodium.secureCopy(raw);
      } finally {
        raw.fillRange(0, raw.length, 0);
      }
    } on VaultFailure {
      throw const VaultFailure(FailureCode.wrongPassword);
    } finally {
      derived.dispose();
    }
  }

  Future<SecureKey> biometricKey(KeyHeader header) async {
    if (header.biometricAlias == null) {
      throw const VaultFailure(FailureCode.biometricUnavailable);
    }
    final raw = await device.unwrap(
      header.biometricAlias!,
      header.biometricBox!,
      biometric: true,
    );
    try {
      if (raw.length != 32) throw const VaultFailure(FailureCode.corrupt);
      return crypto.sodium.secureCopy(raw);
    } finally {
      raw.fillRange(0, raw.length, 0);
    }
  }
}
