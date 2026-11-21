import '../localization.dart';

import 'package:flutter/material.dart';

import '../utils/time_format.dart';
import 'templates.dart';

enum ItemKind {
  account(Icons.key_rounded, Color(0xFF9B9DF3)),
  finance(Icons.credit_card_rounded, Color(0xFF78B7DA)),
  identity(Icons.badge_outlined, Color(0xFFE0AE79)),
  device(Icons.wifi_rounded, Color(0xFF75C7B2)),
  note(Icons.description_outlined, Color(0xFFBA99D8));

  const ItemKind(this.icon, this.color);
  String get label => switch (this) {
    account => copy.libraryKindAccount,
    finance => copy.libraryKindFinance,
    identity => copy.libraryKindIdentity,
    device => copy.libraryKindDevice,
    note => copy.libraryKindNote,
  };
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
    this.template,
  });
  final String id, title, updated, createdAt;
  final String? template;
  ItemTemplate get templateSpec => Templates.resolve(template, kind);
  Map<String, String> get displayFields => templateSpec.canonicalFields(fields);
  FieldSpec? fieldSpec(String label) => templateSpec.field(
    templateSpec.canonicalKey(label, fields[label] ?? '', fields),
  );
  final Set<String> sensitiveFields;
  final ItemKind kind;
  final Map<String, String> fields;
  final List<String> tags;
  final bool favorite;
  final int revision;
  String get modifiedLabel => formatStoredTime(updated);
  String get createdLabel => formatStoredTime(createdAt);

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
    String? template,
  }) => VaultItem(
    id: id,
    template: template ?? this.template,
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
  Iterable<String> get searchTerms sync* {
    yield title;
    yield kind.label;
    yield* tags;
    for (final entry in fields.entries) {
      final spec = fieldSpec(entry.key);
      if (!isSensitive(entry.key) && (spec?.searchable ?? true)) {
        yield entry.value;
      }
    }
    if (templateSpec.id == 'bank_card') {
      final card = digits(displayFields['卡号'] ?? '');
      if (card.length >= 4) yield card.substring(card.length - 4);
    }
  }

  bool matches(String query) => searchTerms.any(
    (value) => value.toLowerCase().contains(query.trim().toLowerCase()),
  );

  bool isSensitive(String label) =>
      sensitiveFields.contains(label) ||
      sensitiveFields.any(
        (key) =>
            templateSpec.canonicalKey(key, fields[key] ?? '', fields) == label,
      ) ||
      (fieldSpec(label)?.secret ?? sensitive(label));

  String get subtitle {
    final values = displayFields;
    if (template == 'passkey') {
      return AppLocalization.messages.credentialPasskeySubtitle(
        values['账号'] ?? '',
        values['网站'] ?? '',
      );
    }
    if (templateSpec.id == 'bank_card') {
      final card = digits(values['卡号'] ?? '');
      return AppLocalization.messages.templateBankSubtitle(
        values['开户银行'] ?? '',
        values['卡种'] ?? '借记卡',
        card.length >= 4 ? card.substring(card.length - 4) : '••••',
      );
    }
    if (kind == ItemKind.account) {
      var account = values['账号'] ?? '';
      if (RegExp(r'^1\d{10}$').hasMatch(account)) {
        account = '${account.substring(0, 3)}****${account.substring(7)}';
      }
      return AppLocalization.messages.templateAccountSubtitle(
        account,
        displayDomain(values['网站'] ?? ''),
      );
    }
    return AppLocalization.messages.commonItemMetadata(
      templateSpec.name,
      modifiedLabel,
    );
  }

  static bool sensitive(String label) => RegExp(
    '密码|卡号|证件|身份证|护照|安全码|恢复码|备用码|助记词|私钥|密钥|授权码|验证码|口令|cvv|cvc|password|secret|token|pin|key',
    caseSensitive: false,
  ).hasMatch(label);

  Map<String, dynamic> toJson() => {
    'id': id,
    if (template != null) 'template': template,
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
      template: json['template'] as String?,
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
