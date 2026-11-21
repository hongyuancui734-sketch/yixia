import '../localization.dart';

import 'dart:convert';
import 'dart:typed_data';

import '../domain/vault_item.dart';
import '../security/vault_crypto.dart';
import 'secure_http.dart';

class VaultSnapshot {
  const VaultSnapshot({
    required this.items,
    required this.histories,
    required this.deleted,
    this.settings = const {},
  });
  final List<VaultItem> items;
  final Map<String, List<VaultItem>> histories;
  final Map<String, dynamic> deleted, settings;
  Map<String, dynamic> toJson() => {
    'format': 1,
    'items': items.map((v) => v.toJson()).toList(),
    'histories': histories.map(
      (k, v) => MapEntry(k, v.map((i) => i.toJson()).toList()),
    ),
    'deleted': deleted,
    'settings': settings,
  };
  factory VaultSnapshot.fromJson(Map<String, dynamic> json) {
    if (json['format'] != 1) {
      throw ServiceFailure(copy.backupErrorVersion);
    }
    final items = (json['items'] as List)
        .map((v) => VaultItem.fromJson(Map<String, dynamic>.from(v as Map)))
        .toList();
    final histories = (json['histories'] as Map).map(
      (k, v) => MapEntry(
        k as String,
        (v as List)
            .map((i) => VaultItem.fromJson(Map<String, dynamic>.from(i as Map)))
            .toList(),
      ),
    );
    final deleted = Map<String, dynamic>.from(json['deleted'] as Map);
    if (items.length > 10000 ||
        items.map((i) => i.id).toSet().length != items.length ||
        histories.values.fold<int>(items.length, (n, v) => n + v.length) >
            20000 ||
        deleted.length > 20000) {
      throw ServiceFailure(copy.backupErrorRecordCount);
    }
    for (final entry in histories.entries) {
      final current = items.where((i) => i.id == entry.key).firstOrNull;
      if (current == null ||
          entry.value.any(
            (i) => i.id != entry.key || i.revision >= current.revision,
          ) ||
          entry.value.map((i) => i.revision).toSet().length !=
              entry.value.length) {
        throw ServiceFailure(copy.backupErrorHistory);
      }
    }
    for (final entry in deleted.entries) {
      if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(entry.key) ||
          entry.value is! Map ||
          entry.value['hash'] is! String ||
          DateTime.tryParse(entry.value['at'] as String? ?? '') == null) {
        throw ServiceFailure(copy.backupErrorDeletion);
      }
    }
    return VaultSnapshot(
      items: items,
      histories: histories,
      deleted: deleted,
      settings: Map<String, dynamic>.from(json['settings'] as Map),
    );
  }
}

class BackupService {
  const BackupService(this.crypto);
  final VaultCrypto crypto;
  static const maxFileBytes = 24 * 1024 * 1024;
  Future<Uint8List> encrypt(VaultSnapshot snapshot, String password) async {
    VaultCrypto.validatePassword(password);
    if (utf8.encode(jsonEncode(snapshot.toJson())).length > 12 * 1024 * 1024) {
      throw ServiceFailure(copy.backupErrorTotalLimit);
    }
    final salt = crypto.random(16);
    final key = await crypto.derive(password, salt);
    try {
      final box = crypto.sealJson(
        snapshot.toJson(),
        key,
        'yixia:backup:1:argon2id:3:67108864:${base64Encode(salt)}',
      );
      final bytes = Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'format': 'yixia-backup',
            'version': 1,
            'kdf': 'argon2id13',
            'operations': 3,
            'memory': 67108864,
            'salt': base64Encode(salt),
            'box': box.toJson(),
          }),
        ),
      );
      if (bytes.length > maxFileBytes) {
        throw ServiceFailure(copy.backupErrorSizeLimit);
      }
      return bytes;
    } finally {
      key.dispose();
    }
  }

  Future<VaultSnapshot> decrypt(Uint8List bytes, String password) async {
    if (bytes.length > maxFileBytes) {
      throw ServiceFailure(copy.backupErrorFileSize);
    }
    try {
      final data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      if (data['format'] != 'yixia-backup' ||
          data['version'] != 1 ||
          data['kdf'] != 'argon2id13' ||
          data['operations'] != 3 ||
          data['memory'] != 67108864) {
        throw const FormatException();
      }
      final salt = base64Decode(data['salt'] as String);
      if (salt.length != 16) throw const FormatException();
      final key = await crypto.derive(password, salt);
      try {
        return VaultSnapshot.fromJson(
          crypto.openJson(
            CipherBlob.fromJson(Map<String, dynamic>.from(data['box'] as Map)),
            key,
            'yixia:backup:1:argon2id:3:67108864:${base64Encode(salt)}',
          ),
        );
      } finally {
        key.dispose();
      }
    } catch (_) {
      throw ServiceFailure(copy.backupErrorDecrypt);
    }
  }

  String recoveryCode() =>
      base64UrlEncode(crypto.random(32)).replaceAll('=', '');
}

String recordFingerprint(VaultCrypto crypto, VaultItem item) {
  final json = item.toJson()..remove('revision');
  Object? canonical(Object? value) {
    if (value is Map) {
      final keys = value.keys.cast<String>().toList()..sort();
      return {for (final k in keys) k: canonical(value[k])};
    }
    if (value is List) return value.map(canonical).toList();
    return value;
  }

  return base64Encode(
    crypto.sodium.crypto.genericHash(
      message: Uint8List.fromList(utf8.encode(jsonEncode(canonical(json)))),
      outLen: 32,
    ),
  );
}

class MergePlan {
  const MergePlan(
    this.snapshot,
    this.added,
    this.changed,
    this.removed,
    this.conflicts,
  );
  final VaultSnapshot snapshot;
  final int added, changed, removed, conflicts;
  String get summary => copy.backupPlanSummary(
    (added).toString(),
    (changed).toString(),
    (removed).toString(),
    (conflicts).toString(),
  );
}

MergePlan mergeSnapshots(
  VaultCrypto crypto,
  VaultSnapshot local,
  VaultSnapshot remote, {
  bool restoreSettings = false,
}) {
  final items = <VaultItem>[], histories = <String, List<VaultItem>>{};
  final deleted = Map<String, dynamic>.from(local.deleted);
  for (final e in remote.deleted.entries) {
    if (!deleted.containsKey(e.key) ||
        (e.value['at'] as String).compareTo(deleted[e.key]['at'] as String) >
            0) {
      deleted[e.key] = e.value;
    }
  }
  var added = 0, changed = 0, removed = 0, conflicts = 0;
  String fingerprint(VaultItem v) => recordFingerprint(crypto, v);
  VaultItem clone(VaultItem value, String id, String title) =>
      VaultItem.fromJson({...value.toJson(), 'id': id, 'title': title});
  void accept(VaultItem current, List<VaultItem> versions) {
    final unique = <String, VaultItem>{};
    for (final v in versions) {
      if (fingerprint(v) != fingerprint(current)) unique[fingerprint(v)] = v;
    }
    final sorted = unique.values.toList()
      ..sort((a, b) => a.updated.compareTo(b.updated));
    var revision = 1;
    histories[current.id] = sorted
        .map((v) => v.copy(revision: revision++))
        .toList()
        .reversed
        .toList();
    items.add(current.copy(revision: revision));
  }

  void conflict(VaultItem value, List<VaultItem> history) {
    final id = crypto.newId();
    final title = copy.backupConflictTitle(value.title);
    accept(
      clone(value, id, title.length > 160 ? title.substring(0, 160) : title),
      history.map((v) => clone(v, id, v.title)).toList(),
    );
    conflicts++;
  }

  final left = {for (final v in local.items) v.id: v},
      right = {for (final v in remote.items) v.id: v};
  for (final id in {...left.keys, ...right.keys}) {
    final a = left[id], b = right[id];
    final ah = local.histories[id] ?? [], bh = remote.histories[id] ?? [];
    final tombstones = [
      if (local.deleted[id] != null) local.deleted[id],
      if (remote.deleted[id] != null) remote.deleted[id],
    ];
    if (tombstones.isNotEmpty) {
      final seen = <String>{};
      for (final pair in [(a, ah), (b, bh)]) {
        final value = pair.$1;
        if (value == null) continue;
        final hash = fingerprint(value);
        if (!tombstones.any((t) => t['hash'] == hash) && seen.add(hash)) {
          conflict(value, pair.$2);
        }
      }
      if (a != null) removed++;
      continue;
    }
    if (a == null) {
      accept(b!, bh);
      added++;
      continue;
    }
    if (b == null) {
      accept(a, ah);
      continue;
    }
    if (fingerprint(a) == fingerprint(b)) {
      accept(a, [...ah, ...bh]);
      continue;
    }
    if (bh.any((v) => fingerprint(v) == fingerprint(a))) {
      accept(b, [...ah, ...bh, a]);
      changed++;
    } else if (ah.any((v) => fingerprint(v) == fingerprint(b))) {
      accept(a, [...ah, ...bh, b]);
    } else {
      accept(a, ah);
      conflict(b, bh);
    }
  }
  return MergePlan(
    VaultSnapshot(
      items: items,
      histories: histories,
      deleted: deleted,
      settings: restoreSettings
          ? {...local.settings, ...remote.settings}
          : local.settings,
    ),
    added,
    changed,
    removed,
    conflicts,
  );
}
