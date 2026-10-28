import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:sodium/sodium_sumo.dart';
import 'package:sqlite3/sqlite3.dart';

import '../domain/vault_item.dart';
import '../security/failure.dart';
import '../security/vault_crypto.dart';

class VaultState {
  const VaultState({
    this.items = const [],
    this.histories = const {},
    this.settings = const {},
  });
  final List<VaultItem> items;
  final Map<String, List<VaultItem>> histories;
  final Map<String, dynamic> settings;
}

/// Only ciphertext, random record identifiers and version numbers enter SQLite.
/// sqlite3 is used directly: it has no default handler that deletes corrupt DBs.
class VaultDatabase {
  VaultDatabase._(this._db, this.crypto, this.vaultId);
  final Database _db;
  final VaultCrypto crypto;
  final String vaultId;
  bool _closed = false;

  static VaultDatabase open(
    String path,
    VaultCrypto crypto,
    String vaultId, {
    required SecureKey key,
    bool create = false,
  }) {
    Database? db;
    try {
      if (!create && !File(path).existsSync()) {
        throw const VaultFailure(FailureCode.corrupt);
      }
      if (create && File(path).existsSync()) {
        throw const VaultFailure(FailureCode.storage);
      }
      db = sqlite3.open(
        path,
        mode: create ? OpenMode.readWriteCreate : OpenMode.readWrite,
      );
      configureCipher(db, crypto, key);
      if (db.select('PRAGMA quick_check').single.values.single != 'ok') {
        throw const VaultFailure(FailureCode.corrupt);
      }
      db.execute('PRAGMA journal_mode = TRUNCATE');
      db.execute('PRAGMA synchronous = FULL');
      db.execute('PRAGMA secure_delete = ON');
      db.execute('PRAGMA temp_store = MEMORY');
      if (create) {
        db.execute(
          'CREATE TABLE entries (slot TEXT PRIMARY KEY, record_id TEXT NOT NULL, revision INTEGER NOT NULL, role TEXT NOT NULL, nonce BLOB NOT NULL, ciphertext BLOB NOT NULL)',
        );
        db.execute(
          'CREATE TABLE catalog (id INTEGER PRIMARY KEY CHECK(id = 1), nonce BLOB NOT NULL, ciphertext BLOB NOT NULL)',
        );
        db.execute('PRAGMA user_version = 1');
      } else if (db.select('PRAGMA user_version').single.values.single != 1) {
        throw const VaultFailure(FailureCode.unsupported);
      }
      return VaultDatabase._(db, crypto, vaultId);
    } on VaultFailure {
      db?.close();
      rethrow;
    } catch (_) {
      db?.close();
      throw const VaultFailure(FailureCode.corrupt);
    }
  }

  /// Fail closed when a build accidentally links ordinary SQLite.
  static void configureCipher(Database db, VaultCrypto crypto, SecureKey key) {
    if (db.select('PRAGMA cipher_version').isEmpty) {
      throw const VaultFailure(FailureCode.unsupported);
    }
    final derived = crypto.sodium.crypto.kdf.deriveFromKey(
      subkeyLen: 32,
      subkeyId: BigInt.one,
      context: 'YIXIADB1',
      masterKey: key,
    );
    final bytes = derived.extractBytes();
    try {
      final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      db.execute("PRAGMA key = \"x'$hex'\"");
      db.execute('PRAGMA cipher_memory_security = ON');
      db.execute('PRAGMA cipher_log_level = NONE');
    } finally {
      bytes.fillRange(0, bytes.length, 0);
      derived.dispose();
    }
  }

  String _context(String role, String id, int revision) =>
      'yixia:1:$vaultId:$role:$id:$revision';
  CipherBlob _blob(Row row) =>
      CipherBlob(row['nonce'] as Uint8List, row['ciphertext'] as Uint8List);

  VaultState read(SecureKey key) {
    try {
      final catalogs = _db.select('SELECT * FROM catalog');
      if (catalogs.length != 1) throw const VaultFailure(FailureCode.corrupt);
      final catalog = crypto.openJson(
        _blob(catalogs.single),
        key,
        _context('catalog', vaultId, 1),
      );
      final expected = Map<String, dynamic>.from(catalog['entries'] as Map);
      final rows = _db.select('SELECT * FROM entries');
      if (rows.length != expected.length || rows.length > 20000) {
        throw const VaultFailure(FailureCode.corrupt);
      }
      final current = <String, VaultItem>{};
      final histories = <String, List<VaultItem>>{};
      for (final row in rows) {
        final slot = row['slot'] as String;
        final descriptor = List<dynamic>.from(expected.remove(slot) as List);
        final id = row['record_id'] as String;
        final revision = row['revision'] as int;
        final role = row['role'] as String;
        if (jsonEncode(descriptor) !=
            jsonEncode([
              id,
              revision,
              role,
              base64Encode(row['nonce'] as Uint8List),
            ])) {
          throw const VaultFailure(FailureCode.corrupt);
        }
        final data = crypto.openJson(
          _blob(row),
          key,
          _context(role, id, revision),
        );
        final item = VaultItem.fromJson(data);
        if (item.id != id || item.revision != revision) {
          throw const VaultFailure(FailureCode.corrupt);
        }
        if (role == 'current' && !current.containsKey(id)) {
          current[id] = item;
        } else if (role == 'history') {
          histories.putIfAbsent(id, () => []).add(item);
        } else {
          throw const VaultFailure(FailureCode.corrupt);
        }
      }
      final order = List<String>.from(catalog['order'] as List);
      if (expected.isNotEmpty ||
          order.length != current.length ||
          order.toSet().length != order.length ||
          order.any((id) => !current.containsKey(id)) ||
          histories.keys.any((id) => !current.containsKey(id))) {
        throw const VaultFailure(FailureCode.corrupt);
      }
      for (final entry in histories.entries) {
        entry.value.sort((a, b) => b.revision.compareTo(a.revision));
        if (entry.value.any(
              (v) => v.revision >= current[entry.key]!.revision,
            ) ||
            entry.value.map((v) => v.revision).toSet().length !=
                entry.value.length) {
          throw const VaultFailure(FailureCode.corrupt);
        }
      }
      return VaultState(
        items: order.map((id) => current[id]!).toList(),
        histories: histories,
        settings: Map<String, dynamic>.from(catalog['settings'] as Map),
      );
    } on VaultFailure {
      rethrow;
    } catch (_) {
      throw const VaultFailure(FailureCode.corrupt);
    }
  }

  void write(VaultState state, SecureKey key) {
    final catalog = <String, dynamic>{};
    final rows = <List<Object?>>[];
    void add(VaultItem item, String role) {
      final slot = '$role:${item.id}:${item.revision}';
      final box = crypto.sealJson(
        item.toJson(),
        key,
        _context(role, item.id, item.revision),
      );
      catalog[slot] = [item.id, item.revision, role, base64Encode(box.nonce)];
      rows.add([slot, item.id, item.revision, role, box.nonce, box.ciphertext]);
    }

    for (final item in state.items) {
      add(item, 'current');
    }
    for (final versions in state.histories.values) {
      for (final version in versions) {
        add(version, 'history');
      }
    }
    if (rows.length > 20000) throw const VaultFailure(FailureCode.storage);
    final box = crypto.sealJson(
      {
        'entries': catalog,
        'order': state.items.map((i) => i.id).toList(),
        'settings': state.settings,
      },
      key,
      _context('catalog', vaultId, 1),
    );
    try {
      _db.execute('BEGIN IMMEDIATE');
      try {
        _db.execute('DELETE FROM entries');
        final insert = _db.prepare(
          'INSERT INTO entries VALUES (?, ?, ?, ?, ?, ?)',
        );
        try {
          for (final row in rows) {
            insert.execute(row);
          }
        } finally {
          insert.close();
        }
        _db.execute('INSERT OR REPLACE INTO catalog VALUES (1, ?, ?)', [
          box.nonce,
          box.ciphertext,
        ]);
        _db.execute('COMMIT');
      } catch (_) {
        _db.execute('ROLLBACK');
        rethrow;
      }
    } catch (_) {
      throw const VaultFailure(FailureCode.storage);
    }
  }

  void close() {
    if (!_closed) {
      _db.close();
      _closed = true;
    }
  }
}
