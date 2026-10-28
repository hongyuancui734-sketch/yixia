import 'package:flutter/foundation.dart';
import 'package:sodium/sodium_sumo.dart';

import '../domain/vault_item.dart';
import '../services/backup_service.dart';
import '../security/failure.dart';
import '../security/vault_crypto.dart';
import '../storage/vault_database.dart';

class VaultRepository extends ChangeNotifier {
  VaultRepository(this.database, this.crypto, this.key, this._state) {
    _index();
  }
  final VaultDatabase database;
  final VaultCrypto crypto;
  final SecureKey key;
  VaultState _state;
  bool _closed = false;
  int generation = 0;
  final Map<String, String> _searchIndex = {};

  void _check() {
    if (_closed) throw const VaultFailure(FailureCode.locked);
  }

  List<VaultItem> get items {
    _check();
    return List.unmodifiable(_state.items);
  }

  Map<String, dynamic> get settings {
    _check();
    return Map.unmodifiable(_state.settings);
  }

  List<VaultItem> history(String id) {
    _check();
    return List.unmodifiable(_state.histories[id] ?? []);
  }

  VaultItem byId(String id) {
    _check();
    return _state.items.firstWhere((e) => e.id == id);
  }

  String newId() {
    _check();
    return crypto.newId();
  }

  void _index() {
    _searchIndex.clear();
    for (final item in _state.items) {
      _searchIndex[item.id] = [
        item.title,
        item.kind.label,
        ...item.tags,
        for (final entry in item.fields.entries)
          if (!item.isSensitive(entry.key)) entry.value,
      ].join('\n').toLowerCase();
    }
  }

  List<VaultItem> search(
    String query, {
    ItemKind? kind,
    bool favorites = false,
  }) {
    _check();
    var q = query.trim().toLowerCase();
    if (RegExp(r'有哪些|列出|所有').hasMatch(q)) {
      if (RegExp(r'银行卡|银行账户|金融').hasMatch(q)) {
        kind = ItemKind.finance;
        q = '';
      } else if (RegExp(r'证件|身份证').hasMatch(q)) {
        kind = ItemKind.identity;
        q = '';
      } else if (q.contains('账号')) {
        kind = ItemKind.account;
        q = '';
      }
    }
    if (RegExp(r'是什么|是多少|哪里|找一下').hasMatch(q)) {
      q = q.replaceAll(RegExp(r'我的|帮我|找一下|密码|是什么|是多少|在哪里|哪里|[？?]'), '').trim();
    }
    return _state.items
        .where(
          (e) =>
              _searchIndex[e.id]!.contains(q) &&
              (kind == null || e.kind == kind) &&
              (!favorites || e.favorite),
        )
        .toList();
  }

  void _commit(VaultState next) {
    _check();
    database.write(next, key);
    // Publish only after the encrypted transaction has committed successfully.
    _state = next;
    generation++;
    _index();
    notifyListeners();
  }

  void save(VaultItem item) {
    _check();
    if (item.title.trim().isEmpty ||
        item.title.length > 160 ||
        item.fields.length > 100 ||
        item.fields.values.any((v) => v.length > 65536)) {
      throw const VaultFailure(FailureCode.storage);
    }
    final old = _state.items.where((v) => v.id == item.id).firstOrNull;
    final now = DateTime.now().toUtc().toIso8601String();
    final value = item.copy(
      revision: (old?.revision ?? 0) + 1,
      updated: now,
      createdAt: old?.createdAt ?? now,
    );
    // Validate before committing; UI cannot create unreadable identifiers.
    VaultItem.fromJson(value.toJson());
    final histories = {..._state.histories};
    if (old != null) histories[item.id] = [old, ...?histories[item.id]];
    _commit(
      VaultState(
        items: [value, ..._state.items.where((v) => v.id != item.id)],
        histories: histories,
        settings: _state.settings,
      ),
    );
  }

  void favorite(String id) {
    final item = byId(id);
    save(item.copy(favorite: !item.favorite));
  }

  void delete(String id) {
    _check();
    final item = byId(id);
    final deleted = Map<String, dynamic>.from(
      _state.settings['deleted'] as Map? ?? {},
    );
    deleted[id] = {
      'hash': recordFingerprint(crypto, item),
      'at': DateTime.now().toUtc().toIso8601String(),
    };
    _commit(
      VaultState(
        items: _state.items.where((v) => v.id != id).toList(),
        histories: {..._state.histories}..remove(id),
        settings: {..._state.settings, 'deleted': deleted},
      ),
    );
  }

  VaultSnapshot snapshot({bool credentials = true}) {
    _check();
    final settings = Map<String, dynamic>.from(_state.settings)
      ..remove('syncConfig')
      ..remove('deleted');
    if (!credentials) {
      settings.remove('textConfig');
      settings.remove('visionConfig');
      settings.remove('mailAccounts');
    }
    return VaultSnapshot(
      items: List.of(_state.items),
      histories: Map.of(_state.histories),
      deleted: Map<String, dynamic>.from(
        _state.settings['deleted'] as Map? ?? {},
      ),
      settings: settings,
    );
  }

  void applySnapshot(
    VaultSnapshot snapshot, {
    required int expectedGeneration,
  }) {
    _check();
    if (generation != expectedGeneration) {
      throw const VaultFailure(FailureCode.busy);
    }
    _commit(
      VaultState(
        items: snapshot.items,
        histories: snapshot.histories,
        settings: {
          ..._state.settings,
          ...snapshot.settings,
          'deleted': snapshot.deleted,
        },
      ),
    );
  }

  void clearHistory(String id) {
    _check();
    _commit(
      VaultState(
        items: _state.items,
        histories: {..._state.histories}..remove(id),
        settings: _state.settings,
      ),
    );
  }

  void restore(String id, VaultItem version) {
    _check();
    if (version.id != id ||
        !history(id).any((v) => v.revision == version.revision)) {
      throw const VaultFailure(FailureCode.corrupt);
    }
    save(version.copy());
  }

  void updateSettings(Map<String, dynamic> values) {
    _commit(
      VaultState(
        items: _state.items,
        histories: _state.histories,
        settings: {..._state.settings, ...values},
      ),
    );
  }

  @override
  void dispose() {
    if (_closed) return;
    _closed = true;
    _state = const VaultState();
    _searchIndex.clear();
    database.close();
    key.dispose();
    super.dispose();
  }
}
