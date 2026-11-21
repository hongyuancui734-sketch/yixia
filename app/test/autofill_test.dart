import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/app.dart';
import 'package:yixia/domain/autofill.dart';
import 'package:yixia/domain/draft_mapping.dart';
import 'package:yixia/domain/templates.dart';
import 'package:yixia/domain/vault_item.dart';

import 'support/test_vault.dart';

VaultItem fictional(
  String id,
  Map<String, String> fields, {
  String? template,
  ItemKind kind = ItemKind.account,
  String title = '虚构资料',
}) => VaultItem(
  id: id.padLeft(32, '0'),
  title: title,
  kind: kind,
  template: template,
  fields: fields,
);

void main() {
  test('host normalization accepts URL, case, port and trailing dot', () {
    expect(
      normalizedHost(' HTTPS://Login.Example.COM.CN.:443/path?q=1 '),
      'login.example.com.cn',
    );
    expect(registrableDomain('login.example.com.cn'), 'example.com.cn');
    expect(registrableDomain('a.example.co.uk'), 'example.co.uk');
    expect(normalizedHost('https://user:secret@example.com'), '');
    expect(normalizedHost('javascript:alert(1)'), '');
    expect(normalizedHost('https://a..example.com'), '');
  });
  test('registrable domains isolate suffixes, tenants and lookalikes', () {
    expect(sameWebsite('login.example.com.cn', 'www.example.com.cn'), isTrue);
    expect(sameWebsite('example.com', 'example.com.attacker.test'), isFalse);
    expect(sameWebsite('one.github.io', 'two.github.io'), isFalse);
    expect(sameWebsite('com.cn', 'com.cn'), isFalse);
    expect(sameWebsite('', ''), isFalse);
    expect(sameWebsite('127.0.0.1', '127.0.0.2'), isFalse);
    expect(sameWebsite('http://127.0.0.1:8080', '127.0.0.1'), isTrue);
  });
  test('candidate roles exclude unrelated types and bank PIN', () {
    final bank = fictional('1', {
      '卡号': '0000000000000000',
      '安全码': '000',
      '有效期': '12/30',
      '取款密码': '000000',
    }, kind: ItemKind.finance);
    final login = fictional('2', {'账号': 'fictional', '密码': 'FICTIONAL'});
    final values = autofillCandidates(
      [bank, login],
      roles: {'cc-number', 'cc-csc', 'cc-exp', 'password'},
      package: '',
      domain: '',
    );
    expect(values.firstWhere((v) => v.item.id == bank.id).fields, {
      'cc-number': '卡号',
      'cc-csc': '安全码',
      'cc-exp': '有效期',
    });
    expect(values.firstWhere((v) => v.item.id == login.id).fields, {
      'password': '密码',
    });
    expect(
      autofillCandidates([bank], roles: {'username'}, package: '', domain: ''),
      isEmpty,
    );
  });
  test('legacy aliases resolve through canonical template roles', () {
    final item = fictional('1', {
      '用户名': 'fictional',
      '登录密码': 'FICTIONAL',
      '网址': 'https://a.example.com.cn',
    });
    final value = autofillCandidates(
      [item],
      roles: {'username', 'password'},
      package: '',
      domain: 'b.example.com.cn',
    ).single;
    expect(value.match, AutofillMatch.website);
    expect(value.fields, {'username': '用户名', 'password': '登录密码'});
  });
  test(
    'package association precedes learned domain, history and inferred site',
    () {
      final packageItem = fictional('1', {'密码': 'FICTIONAL'});
      final domainItem = fictional('2', {'密码': 'FICTIONAL'});
      final historical = fictional('3', {'密码': 'FICTIONAL'});
      final website = fictional('4', {'密码': 'FICTIONAL', '网站': 'example.test'});
      final similar = fictional('5', {'密码': 'FICTIONAL'}, title: 'example');
      final other = fictional('6', {'密码': 'FICTIONAL'});
      final values = autofillCandidates(
        [other, similar, website, historical, domainItem, packageItem],
        roles: {'password'},
        package: 'test.fictional',
        domain: 'a.example.test',
        history: {historical.id},
        associations: [
          AutofillAssociation(
            packageAppId: 'test.fictional',
            domain: '',
            role: 'password',
            itemId: packageItem.id,
            fieldKey: '密码',
          ),
          AutofillAssociation(
            packageAppId: '',
            domain: 'example.test',
            role: 'password',
            itemId: domainItem.id,
            fieldKey: '密码',
          ),
        ],
      );
      expect(
        values.map((v) => v.item.id),
        [
          packageItem,
          domainItem,
          historical,
          website,
          similar,
          other,
        ].map((v) => v.id),
      );
    },
  );
  test('an association cannot redirect an unrelated role to a secret', () {
    final item = fictional('1', {'账号': 'fictional', '密码': 'FICTIONAL'});
    final value = autofillCandidates(
      [item],
      roles: {'username'},
      package: 'test.fictional',
      domain: '',
      associations: [
        AutofillAssociation(
          packageAppId: 'test.fictional',
          domain: '',
          role: 'username',
          itemId: item.id,
          fieldKey: '密码',
        ),
      ],
    ).single;
    expect(value.fields, {'username': '账号'});
    expect(value.match, AutofillMatch.frequent);
  });
  test('same-source history never crosses package association boundary', () {
    const link = AutofillAssociation(
      packageAppId: 'test.fictional.one',
      domain: 'example.test',
      role: 'password',
      itemId: '1',
      fieldKey: '密码',
    );
    expect(link.sourceMatches('test.fictional.two', 'example.test'), isFalse);
    expect(link.sourceMatches('test.fictional.one', 'unrelated.test'), isTrue);
  });
  test('kind inference handles bank, identity, Wi-Fi and fallback', () {
    expect(inferDraftKind('虚构银行卡', {'银行': '虚构银行'}), ItemKind.finance);
    expect(inferDraftKind('虚构身份证', {'证件号码': 'FICTIONAL'}), ItemKind.identity);
    expect(inferDraftKind('虚构 Wi-Fi', {'SSID': 'FICTIONAL'}), ItemKind.device);
    expect(
      inferDraftKind('普通', {'内容': '虚构'}, fallback: ItemKind.note),
      ItemKind.note,
    );
    expect(inferDraftKind('普通', {'账号': 'fictional'}), ItemKind.account);
  });
  test(
    'bank draft canonicalizes aliases without changing credential values',
    () {
      final draft = buildAutofillSuggestionDraft({
        'title': '虚构银行卡',
        'fields': {
          '银行': '虚构银行',
          '银行卡号': '0000 0000 0000 0000',
          'CVV': '000',
          '额外提示': '保留',
        },
      }, '1');
      expect(draft.template, 'bank_card');
      expect(draft.fields, {
        '开户银行': '虚构银行',
        '卡号': '0000 0000 0000 0000',
        '安全码': '000',
        '额外提示': '保留',
      });
    },
  );
  test('combined phone and email split into distinct canonical fields', () {
    final fields = mapDraftFields(Templates.byId('web_account'), {
      '用户名': '13000000000 / fictional@example.test',
      '密码': '13000000000 fictional@example.test',
    });
    expect(fields['绑定手机号'], '13000000000');
    expect(fields.values, contains('fictional@example.test'));
    expect(fields['密码'], '13000000000 fictional@example.test');
  });
  test('field collisions and extra contact values survive mapping', () {
    final fields = mapDraftFields(Templates.byId('web_account'), {
      '手机号': '13000000001',
      '账号': '13000000000 / fictional@example.test / more@example.test',
    });
    expect(fields.values.join(' '), contains('13000000001'));
    expect(fields.values.join(' '), contains('13000000000'));
    expect(fields.values.join(' '), contains('more@example.test'));
  });
  test('share parsing retains unknown keys, repeated keys and narrative', () {
    final fields = parseSharedFields(
      '虚构说明\n用户名：fictional\n未知字段：保留\n未知字段：也保留\nhttps://example.test',
    );
    expect(fields['未知字段'], '保留');
    expect(fields['未知字段 (2)'], '也保留');
    expect(fields['备注'], '虚构说明\nhttps://example.test');
    expect(parseSharedFields('非结构化虚构文本'), isEmpty);
    final draft = mappedDraft(
      id: '1',
      title: '分享的资料',
      fields: parseSharedFields('SSID：虚构网络\n密码：FICTIONAL'),
    );
    expect(draft.kind, ItemKind.device);
    expect(draft.fields['网络名称'], '虚构网络');
  });
  test('system login capture preserves source and maps username/password', () {
    final item = buildAutofillSuggestionDraft({
      'username': 'fictional',
      'password': 'FICTIONAL',
      'domain': 'example.test',
      'package': 'test.fictional',
    }, '1');
    expect(item.template, 'web_account');
    expect(item.fields, {
      '账号': 'fictional',
      '密码': 'FICTIONAL',
      '网站': 'example.test',
      '应用包名': 'test.fictional',
    });
  });
  test('only confirmed success learns encrypted reference-only metadata; dedup and lock guard', () async {
    final test = await makeTestVault(seeded: false);
    addTearDown(test.dispose);
    final repo = test.controller.repository!;
    final item = fictional('1', {
      '账号': 'FICTIONAL-USER',
      '密码': 'FICTIONAL-SECRET',
    });
    repo.save(item);
    final links = [
      AutofillAssociation(
        packageAppId: 'test.fictional',
        domain: 'example.test',
        role: 'password',
        itemId: item.id,
        fieldKey: '密码',
      ),
    ];
    repo.recordAutofillOutcome(links, succeeded: false, pageError: false);
    repo.recordAutofillOutcome(links, succeeded: true, pageError: true);
    expect(repo.autofillAssociations, isEmpty);
    repo.recordAutofillOutcome(links, succeeded: true, pageError: false);
    repo.recordAutofillOutcome(links, succeeded: true, pageError: false);
    expect(repo.autofillAssociations.length, 1);
    expect(jsonEncode(repo.settings), isNot(contains('FICTIONAL-SECRET')));
    expect(jsonEncode(repo.settings), isNot(contains('FICTIONAL-USER')));
    expect(repo.autofillAssociations.single.toJson()['kind'], 'metadata');
    await test.restart();
    expect(test.controller.repository!.autofillAssociations.length, 1);
    expect(
      () =>
          repo.recordAutofillOutcome(links, succeeded: true, pageError: false),
      throwsA(anything),
    );
  });
}
