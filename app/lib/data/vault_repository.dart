import 'package:flutter/foundation.dart';
import 'package:sodium/sodium_sumo.dart';

import '../domain/vault_item.dart';
import '../domain/autofill.dart';
import '../domain/templates.dart';
import '../domain/credentials.dart';
import '../services/backup_service.dart';
import '../security/failure.dart';
import '../security/vault_crypto.dart';
import '../storage/vault_database.dart';

class VaultRepository extends ChangeNotifier {
  VaultRepository(
    this.database,
    this.crypto,
    this.key,
    this._state, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _index();
    purgeExpiredTrash();
  }
  final DateTime Function() _now;
  static const trashRetention = Duration(days: 30);
  Map<String, dynamic> get _trash =>
      Map<String, dynamic>.from(_state.settings['trash'] as Map? ?? {});
  final VaultDatabase database;
  final VaultCrypto crypto;
  final SecureKey key;
  VaultState _state;
  bool _closed = false;
  int generation = 0;
  final Map<String, String> _searchIndex = {};
  final Map<String, List<String>> _passkeyIndex = {};

  void _check() {
    if (_closed) throw const VaultFailure(FailureCode.locked);
  }

  List<VaultItem> get items {
    _check();
    final trash = _trash;
    return List.unmodifiable(
      _state.items.where((item) => !trash.containsKey(item.id)),
    );
  }

  Map<String, dynamic> get settings {
    _check();
    return Map.unmodifiable(_state.settings);
  }

  List<AutofillAssociation> get autofillAssociations {
    _check();
    return ((_state.settings['autofillAssociations'] as List?) ?? const [])
        .whereType<Map>()
        .map((v) => AutofillAssociation.fromJson(Map<String, dynamic>.from(v)))
        .toList();
  }

  /// Called only with a positive, error-free outcome, never on picker selection
  /// or Android's delivery acknowledgement. The repository lock is authoritative.
  void recordAutofillOutcome(
    List<AutofillAssociation> links, {
    required bool succeeded,
    required bool pageError,
  }) {
    _check();
    if (!succeeded || pageError) return;
    final current = autofillAssociations;
    var changed = false;
    for (final link in links) {
      final item = items.where((v) => v.id == link.itemId).firstOrNull;
      if (item == null ||
          item.fields[link.fieldKey]?.isNotEmpty != true ||
          (link.packageAppId.isEmpty && link.domain.isEmpty) ||
          roleName(
                item.fieldSpec(link.fieldKey)?.autofillRole ??
                    AutofillRole.none,
              ) !=
              link.role) {
        continue;
      }
      if (current.any(
        (a) =>
            a.role == link.role &&
            a.packageAppId == link.packageAppId &&
            (link.packageAppId.isNotEmpty || a.domain == link.domain),
      )) {
        continue;
      }
      current.add(link);
      changed = true;
    }
    if (changed) {
      updateSettings({
        'autofillAssociations': current.map((v) => v.toJson()).toList(),
      });
    }
  }

  List<VaultItem> history(String id) {
    _check();
    if (_trash.containsKey(id)) return const [];
    return List.unmodifiable(_state.histories[id] ?? []);
  }

  VaultItem byId(String id) {
    _check();
    return items.firstWhere((e) => e.id == id);
  }

  String newId() {
    _check();
    return crypto.newId();
  }

  List<VaultItem> passkeys(String rpId, {List<String> allowedIds = const []}) {
    _check();
    final unique = <String, VaultItem>{};
    for (final id in _passkeyIndex[rpId] ?? <String>[]) {
      final item = byId(id);
      final record = PasskeyRecord(item);
      if (allowedIds.isNotEmpty && !allowedIds.contains(record.credentialId)) {
        continue;
      }
      final prior = unique[record.credentialId];
      if (prior == null || PasskeyRecord(prior).counter < record.counter) {
        unique[record.credentialId] = item;
      }
    }
    return unique.values.toList();
  }

  void createPasskey(VaultItem item) {
    final record = PasskeyRecord(item);
    _check();
    if (_state.items.any(
      (i) =>
          i.template == PasskeyFields.template &&
          i.fields[PasskeyFields.credentialId] == record.credentialId,
    )) {
      throw const VaultFailure(FailureCode.storage);
    }
    _save(item, credentialWrite: true);
  }

  void advancePasskeyCounter(String id, int expected, int next) {
    final item = byId(id);
    final current = PasskeyRecord(item);
    if (current.counter != expected ||
        next != expected + 1 ||
        next > 0xffffffff) {
      throw const VaultFailure(FailureCode.storage);
    }
    _save(
      item.copy(
        fields: {...item.fields, PasskeyFields.counter: next.toString()},
      ),
      credentialWrite: true,
      retainHistory: false,
    );
  }

  void _index() {
    _searchIndex.clear();
    _passkeyIndex.clear();
    for (final item in items) {
      _searchIndex[item.id] = item.searchTerms.join('\n').toLowerCase();
      if (item.template == PasskeyFields.template) {
        final rpId = item.fields[PasskeyFields.rpId];
        if (rpId != null) (_passkeyIndex[rpId] ??= []).add(item.id);
      }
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
    return items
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

  void save(VaultItem item) => _save(item);

  void _save(
    VaultItem item, {
    bool credentialWrite = false,
    bool retainHistory = true,
  }) {
    _check();
    final prior = _state.items.where((i) => i.id == item.id).firstOrNull;
    if ((item.template == PasskeyFields.template ||
            prior?.template == PasskeyFields.template) &&
        !credentialWrite) {
      if (prior == null ||
          item.template != prior.template ||
          !mapEquals(item.fields, prior.fields)) {
        throw const VaultFailure(FailureCode.storage);
      }
    }
    if (item.title.trim().isEmpty ||
        item.title.length > 160 ||
        item.fields.length > 100 ||
        item.fields.values.any((v) => v.length > 65536)) {
      throw const VaultFailure(FailureCode.storage);
    }
    if (_trash.containsKey(item.id)) {
      throw const VaultFailure(FailureCode.storage);
    }
    final old = _state.items.where((v) => v.id == item.id).firstOrNull;
    final now = _now().toUtc().toIso8601String();
    final value = item.copy(
      revision: (old?.revision ?? 0) + 1,
      updated: now,
      createdAt: old?.createdAt ?? now,
    );
    // Validate before committing; UI cannot create unreadable identifiers.
    VaultItem.fromJson(value.toJson());
    final histories = {..._state.histories};
    if (old != null && retainHistory) {
      histories[item.id] = [old, ...?histories[item.id]];
    }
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

  List<VaultItem> get trashItems {
    _check();
    final trash = _trash;
    return List.unmodifiable(
      _state.items.where((item) => trash.containsKey(item.id)),
    );
  }

  DateTime deletedAt(String id) {
    _check();
    return DateTime.parse(_trash[id] as String);
  }

  void delete(String id) {
    final item = byId(id);
    final at = _now().toUtc().toIso8601String();
    final deleted = Map<String, dynamic>.from(
      _state.settings['deleted'] as Map? ?? {},
    );
    deleted[id] = {'hash': recordFingerprint(crypto, item), 'at': at};
    _commit(
      VaultState(
        items: _state.items,
        histories: _state.histories,
        settings: {
          ..._state.settings,
          'deleted': deleted,
          'trash': {..._trash, id: at},
        },
      ),
    );
  }

  /// Keep original tombstones: existing sync treats every tombstoned ID as
  /// deleted. Restore with a fresh ID, as existing conflict-copy semantics do.
  VaultItem restoreTrash(String id) {
    _check();
    if (!_trash.containsKey(id)) throw const VaultFailure(FailureCode.storage);
    if (!_now().toUtc().isBefore(deletedAt(id).toUtc().add(trashRetention))) {
      purgeExpiredTrash();
      throw const VaultFailure(FailureCode.storage);
    }
    final original = _state.items.firstWhere((item) => item.id == id);
    final newId = crypto.newId();
    VaultItem clone(VaultItem item) =>
        VaultItem.fromJson({...item.toJson(), 'id': newId});
    final restored = clone(original).copy(
      revision: original.revision + 1,
      updated: _now().toUtc().toIso8601String(),
    );
    final histories = {..._state.histories}..remove(id);
    histories[newId] = [clone(original), ...?_state.histories[id]?.map(clone)];
    _commit(
      VaultState(
        items: [restored, ..._state.items.where((item) => item.id != id)],
        histories: histories,
        settings: {..._state.settings, 'trash': _trash..remove(id)},
      ),
    );
    return restored;
  }

  void permanentlyDelete(String id) {
    _check();
    if (!_trash.containsKey(id)) throw const VaultFailure(FailureCode.storage);
    _purgeTrash({id});
  }

  void emptyTrash() {
    _check();
    _purgeTrash(_trash.keys.toSet());
  }

  void purgeExpiredTrash({DateTime? now}) {
    _check();
    final cutoff = (now ?? _now()).toUtc().subtract(trashRetention);
    _purgeTrash({
      for (final entry in _trash.entries)
        if (!DateTime.parse(entry.value as String).toUtc().isAfter(cutoff))
          entry.key,
    });
  }

  void _purgeTrash(Set<String> ids) {
    if (ids.isEmpty) return;
    final trash = _trash..removeWhere((id, _) => ids.contains(id));
    _commit(
      VaultState(
        items: _state.items.where((item) => !ids.contains(item.id)).toList(),
        histories: {..._state.histories}
          ..removeWhere((id, _) => ids.contains(id)),
        settings: {..._state.settings, 'trash': trash},
      ),
    );
  }

  VaultSnapshot snapshot({bool credentials = true}) {
    _check();
    final settings = Map<String, dynamic>.from(_state.settings)
      ..remove('syncConfig')
      ..remove('deleted')
      ..remove('trash');
    if (!credentials) {
      settings.remove('textConfig');
      settings.remove('visionConfig');
      settings.remove('mailAccounts');
    }
    return VaultSnapshot(
      items: List.of(items),
      histories: {
        for (final item in items)
          if (_state.histories.containsKey(item.id))
            item.id: _state.histories[item.id]!,
      },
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
    // Preserve this device's encrypted trash outside the sync payload. A remote
    // tombstone still removes an active record via the unchanged merge engine;
    // retain its local body for the same 30-day recovery window.
    final retained = {for (final item in trashItems) item.id: item};
    final trash = _trash;
    final accepted = snapshot.items.map((item) => item.id).toSet();
    for (final item in items) {
      if (!accepted.contains(item.id) &&
          snapshot.deleted.containsKey(item.id)) {
        retained[item.id] = item;
        trash[item.id] = snapshot.deleted[item.id]['at'];
      }
    }
    for (final id in accepted) {
      retained.remove(id);
      trash.remove(id);
    }
    // A synchronized conflict copy or an older snapshot must not roll back a
    // counter already observed in this vault. Tombstones/merge rules stay intact.
    final counts = <String, int>{};
    String keyFor(VaultItem item) => [
      item.fields[PasskeyFields.rpId],
      item.fields[PasskeyFields.credentialId],
      item.fields[PasskeyFields.publicKey],
    ].join('\n');
    for (final item in [
      ..._state.items,
      ..._state.histories.values.expand((v) => v),
      ...snapshot.items,
      ...snapshot.histories.values.expand((v) => v),
    ]) {
      if (item.template != PasskeyFields.template) continue;
      final counter = PasskeyRecord(item).counter;
      final key = keyFor(item);
      if (counter > (counts[key] ?? -1)) counts[key] = counter;
    }
    final incoming = snapshot.items.map((item) {
      if (item.template != PasskeyFields.template) return item;
      return item.copy(
        fields: {
          ...item.fields,
          PasskeyFields.counter: counts[keyFor(item)].toString(),
        },
      );
    }).toList();
    final incomingSettings = Map<String, dynamic>.from(snapshot.settings)
      ..remove('trash');
    _commit(
      VaultState(
        items: [...incoming, ...retained.values],
        histories: {
          ...snapshot.histories,
          for (final id in retained.keys)
            if (_state.histories.containsKey(id)) id: _state.histories[id]!,
        },
        settings: {
          ..._state.settings,
          ...incomingSettings,
          'deleted': snapshot.deleted,
          'trash': trash,
        },
      ),
    );
    purgeExpiredTrash();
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
    _passkeyIndex.clear();
    database.close();
    key.dispose();
    super.dispose();
  }
}
