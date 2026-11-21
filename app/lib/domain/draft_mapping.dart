import '../localization.dart';
import 'templates.dart';
import 'vault_item.dart';

/// Shared by structured imports, share parsing and system-save drafts.
ItemKind inferDraftKind(
  String title,
  Map<String, String> fields, {
  ItemKind fallback = ItemKind.account,
}) {
  final text = '$title ${fields.keys.join(' ')}'.toLowerCase();
  if (RegExp(
    r'银行卡|开户银行|银行卡号|卡号|银行|安全码|cvv|card_number|credit.?card|debit.?card',
  ).hasMatch(text)) {
    return ItemKind.finance;
  }
  if (RegExp(r'身份证|证件|护照|驾驶证|社保|医保|passport|identity').hasMatch(text)) {
    return ItemKind.identity;
  }
  if (RegExp(r'wi.?fi|ssid|无线|路由器|网络名称').hasMatch(text)) return ItemKind.device;
  return fallback;
}

Map<String, String> mapDraftFields(
  ItemTemplate template,
  Map<String, String> input,
) {
  final expanded = <String, String>{};
  void add(String key, String value) {
    var name = key;
    for (var n = 2; expanded.containsKey(name); n++) {
      name = '$key ($n)';
    }
    expanded[name] = value;
  }

  for (final entry in input.entries) {
    final spec = template.field(entry.key);
    if (spec?.secret == true ||
        !RegExp(
          r'账号|用户名|联系|手机|邮箱|phone|email',
          caseSensitive: false,
        ).hasMatch(entry.key)) {
      add(entry.key, entry.value);
      continue;
    }
    final emails = RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}')
        .allMatches(entry.value)
        .map((m) => m.group(0)!)
        .toList();
    final phones = RegExp(r'(?<!\d)(?:\+86[ -]?)?1[3-9]\d(?:[ -]?\d){8}(?!\d)')
        .allMatches(entry.value)
        .map((m) => m.group(0)!)
        .toList();
    if (emails.isNotEmpty && phones.isNotEmpty) {
      add('手机号', phones.first);
      add('邮箱', emails.first);
      final remainder = entry.value
          .replaceFirst(phones.first, '')
          .replaceFirst(emails.first, '')
          .replaceAll(RegExp(r'[\s,，;；/＋+|]+'), '');
      if (remainder.isNotEmpty || phones.length > 1 || emails.length > 1) {
        add(entry.key, entry.value);
      }
    } else {
      add(entry.key, entry.value);
    }
  }
  return template.canonicalFields(expanded);
}

Map<String, String> parseSharedFields(String text) {
  final fields = <String, String>{};
  final other = <String>[];
  for (final line in text.split('\n')) {
    final match = RegExp(r'^\s*([^:：]{1,50})[:：]\s*(.*)$').firstMatch(line);
    if (match == null || RegExp(r'^\s*https?://').hasMatch(line)) {
      other.add(line);
      continue;
    }
    final key = match.group(1)!.trim(), value = match.group(2)!;
    // Preserve repeated/unknown keys instead of silently losing user input.
    var name = key;
    for (var n = 2; fields.containsKey(name); n++) {
      name = '$key ($n)';
    }
    fields[name] = value;
  }
  if (fields.isNotEmpty && other.any((v) => v.trim().isNotEmpty)) {
    var key = fields.containsKey('备注') ? '分享原文' : '备注';
    while (fields.containsKey(key)) {
      key = '$key (2)';
    }
    fields[key] = other.join('\n');
  }
  return fields;
}

VaultItem mappedDraft({
  required String id,
  required String title,
  required Map<String, String> fields,
  ItemKind fallback = ItemKind.account,
  List<String> tags = const [],
}) {
  final kind = inferDraftKind(title, fields, fallback: fallback);
  final template = Templates.infer(kind, fields);
  return VaultItem(
    id: id,
    title: title,
    kind: kind,
    template: template.id,
    fields: mapDraftFields(template, fields),
    tags: tags,
  );
}

/// Native handoffs remain editable drafts until the user explicitly saves.
VaultItem buildIncomingDraft(Map<String, dynamic> source, String id) {
  final text = source['text'] as String? ?? '';
  final fields = <String, String>{
    ...parseSharedFields(text),
    if (source['fields'] is Map)
      ...Map<String, String>.from(source['fields'] as Map),
    for (final pair in {
      'username': '账号',
      'password': '密码',
      'domain': '网站',
      'package': '应用包名',
      'sourceApp': '来源应用',
    }.entries)
      if ((source[pair.key] as String? ?? '').isNotEmpty)
        pair.value: source[pair.key] as String,
  };
  final url = RegExp(r'https?://[^\s<>]+').firstMatch(text)?.group(0);
  if (url != null) fields.putIfAbsent('网站', () => url);
  // Also accept compact, single-line login shares without changing values.
  for (final match in RegExp(
    r'(账号|用户名|密码|username|password)[:：]\s*(.*?)(?=\s+(?:账号|用户名|密码|username|password)[:：]|$)',
    caseSensitive: false,
  ).allMatches(text)) {
    fields[match.group(1)!] = match.group(2)!;
  }
  final credentials = fields.keys.any(
    (k) => RegExp(
      r'账号|用户名|密码|username|password',
      caseSensitive: false,
    ).hasMatch(k),
  );
  if (text.isNotEmpty &&
      !credentials &&
      url == null &&
      parseSharedFields(text).isEmpty) {
    fields['内容'] = text;
  }
  final title = [
    source['title'],
    source['sourceApp'],
    source['domain'],
    url == null ? null : Uri.tryParse(url)?.host,
    source['package'],
    if (!credentials) text.split('\n').first,
    copy.autofillNewLogin,
  ].whereType<String>().firstWhere((v) => v.trim().isNotEmpty).trim();
  return mappedDraft(
    id: id,
    title: title.length > 80 ? title.substring(0, 80) : title,
    fields: fields,
    fallback: fields.containsKey('内容') ? ItemKind.note : ItemKind.account,
  );
}

VaultItem relatedDraft(VaultItem item, String id, {required bool duplicate}) =>
    VaultItem(
      id: id,
      title: duplicate
          ? copy.detailDuplicateTitle(
              item.title.length > 77 ? item.title.substring(0, 77) : item.title,
            )
          : '',
      kind: item.kind,
      template: item.templateSpec.id,
      fields: duplicate ? Map.of(item.displayFields) : const {},
      tags: duplicate ? List.of(item.tags) : const [],
      sensitiveFields: duplicate ? Set.of(item.sensitiveFields) : const {},
    );

/// Conservative fast path: unknown names, residual prose or an unclassified
/// note go to AI. The original draft remains available if AI is unavailable.
bool incomingNeedsAi(Map<String, dynamic> source, VaultItem draft) {
  final text = source['text'] as String? ?? '';
  final fields = draft.displayFields;
  for (final entry in fields.entries) {
    if ({'应用包名', '来源应用'}.contains(entry.key)) continue;
    if ({'备注', '分享原文'}.contains(entry.key) &&
        entry.value.trim() == fields['网站']?.trim()) {
      continue;
    }
    if (draft.templateSpec.field(entry.key) == null ||
        {'备注', '分享原文', '内容'}.contains(entry.key)) {
      return true;
    }
  }
  if (draft.kind == ItemKind.note && text.trim().isNotEmpty) return true;
  return !fields.keys.any(
    (key) =>
        !{'应用包名', '来源应用', '网站'}.contains(key) &&
        draft.templateSpec.field(key) != null,
  );
}

/// Never discard known fields or the original source when AI reclassifies it.
VaultItem mergeAiDraft(
  VaultItem original,
  VaultItem suggestion, {
  String raw = '',
}) {
  final template = suggestion.templateSpec;
  final fields = template.canonicalFields({
    ...suggestion.fields,
    ...template.canonicalFields(original.fields),
  });
  String? rawKey;
  if (raw.isNotEmpty && !fields.containsValue(raw)) {
    var name = '分享原文';
    while (fields.containsKey(name)) {
      name = '$name (2)';
    }
    fields[name] = raw;
    rawKey = name;
  }
  return original.copy(
    title: suggestion.title,
    kind: suggestion.kind,
    template: template.id,
    fields: fields,
    tags: suggestion.tags,
    sensitiveFields: {
      ...original.sensitiveFields,
      ...suggestion.sensitiveFields,
      ?rawKey,
      for (final entry in fields.entries)
        if (raw.isNotEmpty && raw == entry.value) entry.key,
      for (final entry in original.fields.entries)
        if (original.isSensitive(entry.key))
          template.canonicalKey(entry.key, entry.value, original.fields),
    },
  );
}
