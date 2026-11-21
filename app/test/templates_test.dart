import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/domain/bank_data.dart';
import 'package:yixia/domain/templates.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/features/template_field.dart';
import 'package:yixia/services/ai_service.dart';

import 'support/test_vault.dart';

// Entirely fictional values: no real identity, account, credential or card.
const fictionalNumber = '00000020000101001';
String fictionalIdentity() {
  const weights = [7, 9, 10, 5, 8, 4, 2, 1, 6, 3, 7, 9, 10, 5, 8, 4, 2];
  var sum = 0;
  for (var i = 0; i < 17; i++) {
    sum += int.parse(fictionalNumber[i]) * weights[i];
  }
  return '$fictionalNumber${'10X98765432'[sum % 11]}';
}

VaultItem item({
  String? template,
  ItemKind kind = ItemKind.finance,
  Map<String, String> fields = const {},
}) => VaultItem(
  id: '000000000000000000000000000000aa',
  title: '虚构模板测试',
  kind: kind,
  template: template,
  fields: fields,
  createdAt: '2026-01-01T00:00:00Z',
  updated: '2026-01-01T00:00:00Z',
);
void main() {
  test('registry has fourteen specialized templates plus custom and all required field types', () {
    expect(Templates.all.length, 16);
    expect(Templates.all.map((t) => t.id).toSet().length, 16);
    expect(
      Templates.all.expand((t) => t.fields).map((f) => f.type).toSet(),
      containsAll([
        FieldType.text,
        FieldType.password,
        FieldType.number,
        FieldType.cardNumber,
        FieldType.expiry,
        FieldType.date,
        FieldType.phone,
        FieldType.email,
        FieldType.url,
        FieldType.multiline,
        FieldType.singleChoice,
      ]),
    );
    for (final template in Templates.all) {
      expect(
        template.fields.map((f) => f.label).toSet().length,
        template.fields.length,
      );
    }
  });
  test('core bank fields are short and long tail remains optional', () {
    final bank = Templates.byId('bank_card');
    expect(bank.fields.where((f) => !f.more).map((f) => f.label), [
      '开户银行',
      '卡号',
      '卡种',
      '持卡人',
      '有效期',
      '取款密码',
    ]);
    expect(
      bank.fields.any((f) => ['账单日', '还款日', '客服电话'].contains(f.label)),
      isFalse,
    );
    expect(bank.field('开户支行')!.more, isTrue);
    expect(bank.defaults['卡种'], '借记卡');
    expect(
      banks,
      containsAll([
        '工商银行',
        '建设银行',
        '农业银行',
        '中国银行',
        '交通银行',
        '邮储银行',
        '招商银行',
        '中信银行',
        '平安银行',
      ]),
    );
    expect(ethnicities.toSet().length, 56);
  });
  test('bank list covers city banks and matches by pinyin', () {
    expect(banks, contains('龙江银行'));
    expect(banks, containsAll(['哈尔滨银行', '盛京银行', '吉林银行', '青岛银行']));
    expect(banks.length, greaterThan(150));
    expect(banks.toSet().length, banks.length);
    expect(suggestionMatchesQuery('龙江银行', '龙江'), isTrue);
    expect(suggestionMatchesQuery('龙江银行', 'longjiang'), isTrue);
    expect(suggestionMatchesQuery('龙江银行', 'lj'), isTrue);
    expect(suggestionMatchesQuery('龙江银行', 'gongshang'), isFalse);
    expect(suggestionMatchesQuery('工商银行', 'gongshang'), isTrue);
    expect(suggestionMatchesQuery('工商银行', 'gsyh'), isTrue);
    expect(suggestionMatchesQuery('工商银行', 'gs'), isTrue);
    expect(suggestionMatchesQuery('朝阳银行', 'chaoyang'), isTrue);
    expect(suggestionMatchesQuery('汉族', '汉'), isTrue);
    expect(suggestionMatchesQuery('汉族', 'han'), isFalse);
    expect(suggestionMatchesQuery('汉族', ''), isTrue);
  });
  test(
    'legacy defaults keep generic identity and optional template serialization',
    () {
      final old = item(
        kind: ItemKind.identity,
        fields: {'证件号码': 'FICTIONAL-PASSPORT', '有效期': '旧格式'},
      );
      expect(old.templateSpec.id, 'other_identity');
      expect(old.displayFields, old.fields);
      expect(old.toJson().containsKey('template'), isFalse);
      expect(VaultItem.fromJson(old.toJson()).template, isNull);
      expect(
        VaultItem.fromJson(old.copy(template: 'passport').toJson()).template,
        'passport',
      );
      expect(
        Templates.resolve('future_template', ItemKind.identity).id,
        'other_identity',
      );
    },
  );
  test(
    'bank aliases map by context without changing values or losing collisions',
    () {
      final template = Templates.byId('bank_card');
      final source = {
        'bank': ' 虚构银行 ',
        'card_no': '1111 2222',
        '持有人': ' ZHANG SAN ',
        'CVV': '000',
        '开户行': '虚构支行',
        '额外': '原值',
      };
      final mapped = template.canonicalFields(source);
      expect(mapped, {
        '开户银行': ' 虚构银行 ',
        '卡号': '1111 2222',
        '持卡人': ' ZHANG SAN ',
        '安全码': '000',
        '开户支行': '虚构支行',
        '额外': '原值',
      });
      expect(source['bank'], ' 虚构银行 ');
      expect(template.canonicalFields({'开户银行': '甲', 'bank': '乙'}), {
        '开户银行': '甲',
        'bank': '乙',
      });
      expect(template.canonicalFields({'开户行': '虚构银行'})['开户银行'], '虚构银行');
    },
  );
  test('account email alias depends on existing username and aliases are case insensitive', () {
    final template = Templates.byId('web_account');
    expect(
      template.canonicalFields({'email': 'fixture@example.invalid'})['账号'],
      'fixture@example.invalid',
    );
    expect(
      template.canonicalFields({
        'USERNAME': 'exact',
        'email': 'fixture@example.invalid',
        'PWD': ' pass ',
      }),
      {'账号': 'exact', '绑定邮箱': 'fixture@example.invalid', '密码': ' pass '},
    );
  });
  test(
    'identity aliases only become identity number inside explicit template',
    () {
      const values = {
        '证件号码': 'unchanged',
        '有效期': '2026.01.01-2036.01.01',
        '地址': '虚构地址',
        '发证机关': '虚构机关',
      };
      expect(
        Templates.byId('cn_id_card').canonicalFields(values).keys,
        containsAll(['身份证号码', '有效期限', '住址', '签发机关']),
      );
      expect(
        Templates.byId('other_identity').canonicalFields(values)['证件号码'],
        'unchanged',
      );
    },
  );
  test('card normalize display length and Luhn warning are independent', () {
    final spec = Templates.byId('bank_card').field('卡号')!;
    expect(spec.normalize('4111-1111 1111 1111'), '4111111111111111');
    expect(spec.display('4111111111111111111'), '4111 1111 1111 1111 111');
    expect(spec.validate('123'), isNotNull);
    expect(spec.validate('4111111111111112'), isNull);
    expect(spec.warning('4111111111111112'), isNotNull);
    expect(luhn('4111111111111111'), isTrue);
  });
  test('expiry paste formats month and year and rejects invalid months', () {
    const spec = FieldSpec('有效期', type: FieldType.expiry);
    for (final value in ['1230', '12/2030', '2030-12', '2030/12']) {
      expect(spec.normalize(value), '12/30');
    }
    expect(spec.validate('1330'), isNotNull);
    expect(spec.validate('0030'), isNotNull);
    expect(spec.validate('1230'), isNull);
  });
  test('phone grouping and credentials preserve exact characters', () {
    const phone = FieldSpec('手机号', type: FieldType.phone);
    expect(phone.normalize('+86 138-0000-0000'), '+8613800000000');
    expect(phone.display('13800000000'), '138 0000 0000');
    expect(phone.warning('555'), isNotNull);
    expect(
      Templates.byId('web_account').field('密码')!.normalize(' secret '),
      ' secret ',
    );
    expect(
      Templates.byId('web_account').field('账号')!.normalize(' name '),
      ' name ',
    );
    expect(Templates.byId('wifi').field('网络名称')!.normalize(' SSID '), ' SSID ');
  });
  test('identity checksum failure warns and malformed birth date blocks', () {
    const spec = FieldSpec('身份证号码', type: FieldType.identityNumber);
    final id = fictionalIdentity();
    expect(validIdentityChecksum(id), isTrue);
    expect(spec.validate(id), isNull);
    expect(spec.warning(id), isNull);
    final bad = '${id.substring(0, 17)}${id.endsWith('0') ? '1' : '0'}';
    expect(spec.validate(bad), isNull);
    expect(spec.warning(bad), isNotNull);
    expect(spec.validate('000000200002300010'), isNotNull);
    expect(spec.validate('000000000101001'), isNull);
    expect(spec.warning('000000000101001'), isNotNull);
  });
  test(
    'security code blocks length while PIN only warns and is not copyable',
    () {
      final bank = Templates.byId('bank_card');
      expect(bank.field('安全码')!.validate('12'), isNotNull);
      expect(bank.field('安全码')!.validate('1234'), isNull);
      expect(bank.field('取款密码')!.validate('123'), isNull);
      expect(bank.field('取款密码')!.warning('123'), isNotNull);
      expect(bank.field('取款密码')!.copyable, isFalse);
    },
  );
  test('website rejects dangerous schemes and hostname descriptions', () {
    const spec = FieldSpec('网站', type: FieldType.url);
    expect(
      spec.normalize('login.taobao.com/path'),
      'https://login.taobao.com/path',
    );
    for (final value in [
      'javascript:alert(1)',
      'file:///tmp/demo',
      'intent://demo',
      '淘宝',
      'https://bad..host',
    ]) {
      expect(spec.validate(value), isNotNull, reason: value);
    }
    expect(spec.validate('taobao.com'), isNull);
    expect(
      displayDomain('https://login.example.com.cn/path'),
      'example.com.cn',
    );
  });
  test('email and package validators accept only proper shapes', () {
    expect(
      const FieldSpec('邮箱', type: FieldType.email).validate('x@invalid'),
      isNotNull,
    );
    expect(
      const FieldSpec(
        '邮箱',
        type: FieldType.email,
      ).validate('fixture@example.invalid'),
      isNull,
    );
    final spec = Templates.byId('web_account').field('应用包名')!;
    expect(spec.validate('com.example.fictional\ncom.example.other'), isNull);
    expect(spec.validate('not a package'), isNotNull);
  });
  test('dates check real calendar and date ranges allow long term', () {
    expect(parseDate('2026-02-30'), isNull);
    expect(parseDate('2024-02-29'), isNotNull);
    expect(validDateRange('2026.01.01-2036.01.01'), isTrue);
    expect(validDateRange('2026-01-01 至 长期'), isTrue);
    expect(validDateRange('长期'), isTrue);
    expect(validDateRange('2036-01-01 至 2026-01-01'), isFalse);
  });
  test('expiration status uses month end and document warning windows', () {
    final bank = Templates.byId('bank_card');
    expect(
      expirationLabel(bank, {'有效期': '12/30'}, now: DateTime(2030, 12, 31)),
      '即将到期',
    );
    expect(
      expirationLabel(bank, {'有效期': '12/30'}, now: DateTime(2031, 1, 1)),
      '已过期',
    );
    expect(
      expirationLabel(Templates.byId('passport'), {
        '有效期至': '2030-06-01',
      }, now: DateTime(2030, 1, 1)),
      '即将到期',
    );
    expect(
      expirationLabel(Templates.byId('cn_id_card'), {'有效期限': '长期'}),
      isNull,
    );
  });
  test('autofill roles are declarations and sensitive template values never enter search', () {
    expect(
      Templates.byId('web_account').field('网站')!.autofillRole,
      AutofillRole.website,
    );
    final bank = item(
      fields: {'CVV': '987', '卡号': '4111111111111234', '银行': '虚构银行'},
    );
    expect(bank.isSensitive('CVV'), isTrue);
    expect(bank.matches('987'), isFalse);
    expect(bank.matches('4111111111111234'), isFalse);
    expect(bank.matches('1234'), isTrue);
    expect(bank.subtitle, '虚构银行 · 借记卡 · 尾号 1234');
    final note = item(
      kind: ItemKind.note,
      template: 'recovery_codes',
      fields: {'恢复码': 'FICTIONAL-SECRET', '助记词': 'FICTIONAL-WORDS'},
    );
    expect(note.matches('FICTIONAL-SECRET'), isFalse);
    expect(note.isSensitive('助记词'), isTrue);
  });
  test('AI normalization changes names only and infers explicit sensitive templates', () {
    final draft = AiDraft('虚构', ItemKind.finance, {
      'bank': ' 假银行 ',
      'CVV': '000',
      'card_no': ' 123 ',
    }, []).item('000000000000000000000000000000aa');
    expect(draft.template, 'bank_card');
    expect(Map.of(draft.fields)..remove('备注'), {
      '开户银行': ' 假银行 ',
      '安全码': '000',
      '卡号': ' 123 ',
    });
    expect(draft.fields['备注'], contains('卡号'));
    expect(draft.fields['备注'], contains('核对'));
    expect(draft.isSensitive('安全码'), isTrue);
  });
  test(
    'input formatter formats paste and keeps a valid cursor during edits',
    () {
      for (final pair in [
        (FieldType.cardNumber, '4111111111111111', '4111 1111 1111 1111'),
        (FieldType.expiry, '1230', '12/30'),
        (FieldType.phone, '13800000000', '138 0000 0000'),
      ]) {
        final value = TextEditingValue(
          text: pair.$2,
          selection: TextSelection.collapsed(offset: pair.$2.length),
        );
        final out = TemplateInputFormatter(FieldSpec('测试', type: pair.$1))
            .formatEditUpdate(TextEditingValue.empty, value);
        expect(out.text, pair.$3);
        expect(out.selection.baseOffset, inInclusiveRange(0, out.text.length));
      }
    },
  );
  test('repository indexes only tail and non-sensitive fields, clears on lock, preserves history', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    final repo = fixture.controller.repository!;
    final old = item(
      fields: {
        '卡号': '4111111111111234',
        'CVV': 'FICTIONAL-HIDDEN',
        '银行': '虚构银行',
        '持有人': '虚构姓名',
      },
    );
    repo.save(old);
    expect(repo.search('1234').map((e) => e.id), contains(old.id));
    expect(repo.search('FICTIONAL-HIDDEN'), isEmpty);
    final current = repo.byId(old.id);
    repo.save(
      current.copy(template: 'bank_card', fields: current.displayFields),
    );
    expect(repo.history(old.id).first.fields.containsKey('银行'), isTrue);
    expect(repo.byId(old.id).fields.containsKey('开户银行'), isTrue);
    fixture.controller.lock();
    expect(() => repo.search('1234'), throwsA(anything));
  });
}
