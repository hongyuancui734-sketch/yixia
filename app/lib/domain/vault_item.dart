import 'package:flutter/material.dart';

enum ItemKind {
  account('账号密码', Icons.key_rounded, Color(0xFF9B9DF3)),
  finance('金融资料', Icons.credit_card_rounded, Color(0xFF78B7DA)),
  identity('身份证件', Icons.badge_outlined, Color(0xFFE0AE79)),
  device('设备与网络', Icons.wifi_rounded, Color(0xFF75C7B2)),
  note('私人笔记', Icons.description_outlined, Color(0xFFBA99D8));

  const ItemKind(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
  List<String> get fields => switch (this) {
    account => ['账号', '密码', '网站'],
    finance => ['持有人', '卡号', '银行'],
    identity => ['姓名', '证件号码', '有效期'],
    device => ['网络名称', '密码', '设备编号'],
    note => ['内容'],
  };
}

@immutable
class VaultItem {
  const VaultItem({
    required this.id,
    required this.title,
    required this.kind,
    required this.fields,
    this.tags = const [],
    this.favorite = false,
    this.revision = 1,
    this.updated = '刚刚',
    this.createdAt = '',
    this.sensitiveFields = const {},
  });
  final String id, title, updated, createdAt;
  final Set<String> sensitiveFields;
  final ItemKind kind;
  final Map<String, String> fields;
  final List<String> tags;
  final bool favorite;
  final int revision;
  String get modifiedLabel => _timeLabel(updated);
  String get createdLabel => _timeLabel(createdAt);
  static String _timeLabel(String value) {
    final time = DateTime.tryParse(value)?.toLocal();
    if (time == null) return value;
    String pad(int v) => v.toString().padLeft(2, '0');
    return '${time.year}/${pad(time.month)}/${pad(time.day)} ${pad(time.hour)}:${pad(time.minute)}';
  }

  VaultItem copy({
    String? title,
    ItemKind? kind,
    Map<String, String>? fields,
    List<String>? tags,
    bool? favorite,
    int? revision,
    String? updated,
    String? createdAt,
    Set<String>? sensitiveFields,
  }) => VaultItem(
    id: id,
    title: title ?? this.title,
    kind: kind ?? this.kind,
    fields: Map.unmodifiable(fields ?? this.fields),
    tags: List.unmodifiable(tags ?? this.tags),
    favorite: favorite ?? this.favorite,
    revision: revision ?? this.revision,
    updated: updated ?? this.updated,
    createdAt: createdAt ?? this.createdAt,
    sensitiveFields: Set.unmodifiable(sensitiveFields ?? this.sensitiveFields),
  );
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    // Sensitive field values never participate in the demonstration search.
    return [
      title,
      kind.label,
      ...tags,
      for (final entry in fields.entries)
        if (!isSensitive(entry.key)) entry.value,
    ].any((v) => v.toLowerCase().contains(q));
  }

  bool isSensitive(String label) =>
      sensitiveFields.contains(label) || sensitive(label);
  static bool sensitive(String label) => RegExp(
    '密码|卡号|证件|密钥|授权码|验证码|口令|password|secret|token|pin|key',
    caseSensitive: false,
  ).hasMatch(label);

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'kind': kind.name,
    'fields': fields,
    'tags': tags,
    'favorite': favorite,
    'revision': revision,
    'updated': updated,
    'createdAt': createdAt,
    'sensitiveFields': sensitiveFields.toList(),
  };

  factory VaultItem.fromJson(Map<String, dynamic> json) {
    final item = VaultItem(
      id: json['id'] as String,
      title: json['title'] as String,
      kind: ItemKind.values.byName(json['kind'] as String),
      fields: Map.unmodifiable(Map<String, String>.from(json['fields'] as Map)),
      tags: List.unmodifiable(List<String>.from(json['tags'] as List)),
      favorite: json['favorite'] as bool,
      revision: json['revision'] as int,
      updated: json['updated'] as String,
      createdAt: json['createdAt'] as String,
      sensitiveFields: Set.unmodifiable(
        Set<String>.from(json['sensitiveFields'] as List),
      ),
    );
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(item.id) ||
        item.title.trim().isEmpty ||
        item.revision < 1 ||
        item.fields.length > 100 ||
        item.title.length > 160 ||
        item.fields.entries.any(
          (e) => e.key.isEmpty || e.key.length > 100 || e.value.length > 65536,
        ) ||
        item.tags.length > 100 ||
        item.tags.any((t) => t.length > 100) ||
        item.sensitiveFields.length > 100) {
      throw const FormatException('Invalid record');
    }
    DateTime.parse(item.createdAt);
    DateTime.parse(item.updated);
    return item;
  }
}
