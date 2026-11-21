import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/domain/draft_mapping.dart';
import 'package:yixia/domain/password_generator.dart';
import 'package:yixia/domain/vault_item.dart';

void main() {
  test('plain share keeps credentials URL and source association', () {
    final draft = buildIncomingDraft({
      'text': '用户名: fixture\n密码: DEMO-ONLY\nhttps://example.invalid/login',
      'package': 'invalid.fixture',
      'sourceApp': '虚构应用',
    }, 'new');
    expect(draft.displayFields['账号'], 'fixture');
    expect(draft.displayFields['密码'], 'DEMO-ONLY');
    expect(draft.displayFields['网站'], 'https://example.invalid/login');
    expect(draft.displayFields['应用包名'], 'invalid.fixture');
    expect(draft.displayFields['来源应用'], '虚构应用');
  });
  test('single line share parses separate values', () {
    final draft = buildIncomingDraft({
      'text': '账号: fixture 密码: DEMO-ONLY',
    }, 'new');
    expect(draft.displayFields['账号'], 'fixture');
    expect(draft.displayFields['密码'], 'DEMO-ONLY');
  });
  test('unstructured share preserves the complete note', () {
    final draft = buildIncomingDraft({'text': '虚构备忘\n需要保留的原文'}, 'new');
    expect(draft.kind, ItemKind.note);
    expect(draft.displayFields['内容'], '虚构备忘\n需要保留的原文');
  });
  test('related draft clears values while duplicate gets a fresh identity', () {
    const item = VaultItem(
      id: 'old',
      title: '虚构资料',
      kind: ItemKind.account,
      template: 'web_account',
      fields: {'账号': 'fixture', '密码': 'DEMO-ONLY'},
      sensitiveFields: {'密码'},
    );
    expect(relatedDraft(item, 'empty', duplicate: false).fields, isEmpty);
    final clone = relatedDraft(item, 'copy', duplicate: true);
    expect(clone.id, 'copy');
    expect(clone.title, '虚构资料 副本');
    expect(clone.fields, item.fields);
    expect(clone.template, item.template);
    expect(clone.sensitiveFields, contains('密码'));
  });
  test('generator settings round trip and enforce selected groups', () {
    final options = PasswordOptions(length: 48);
    final restored = PasswordOptions.fromMap(options.toMap());
    final result = restored.generate();
    expect(result.length, 48);
    for (final group in restored.groups) {
      expect(result.split('').any(group.contains), isTrue);
    }
    expect(RegExp(r'[0O1Il|]').hasMatch(result), isFalse);
    expect(restored.entropyBits, greaterThan(200));
    final digits = PasswordOptions(upper: false, lower: false, symbols: false);
    expect(digits.generate(), matches(RegExp(r'^[2-9]{24}$')));
  });
  test('empty generator character set cannot generate a password', () {
    expect(
      () => PasswordOptions(
        upper: false,
        lower: false,
        digits: false,
        symbols: false,
      ).generate(),
      throwsStateError,
    );
  });
}
