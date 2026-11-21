import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/domain/draft_mapping.dart';
import 'package:yixia/domain/password_health.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/services/ai_prompts.dart';
import 'package:yixia/services/ai_service.dart';
import 'package:yixia/services/ai_workspace.dart';
import 'package:yixia/services/secure_http.dart';

import 'support/test_vault.dart';

class WorkspaceService extends AiService {
  final requests = <String>[];
  String response = '{"matches":[],"suggestions":[]}';
  void Function()? onRequest;
  @override
  Future<String> complete(
    AiConfig config,
    String text, {
    Uint8List? image,
    String mime = 'image/jpeg',
  }) async {
    requests.add(text);
    onRequest?.call();
    return response;
  }
}

class PromptHttp extends SecureHttp {
  late Map<String, dynamic> body;
  @override
  Future<HttpResult> request(
    String method,
    Uri uri, {
    Map<String, String> headers = const {},
    List<int>? body,
    int maxBytes = 4194304,
  }) async {
    this.body = jsonDecode(utf8.decode(body!)) as Map<String, dynamic>;
    return HttpResult(
      200,
      Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'fixture'},
              },
            ],
            'content': [
              {'type': 'text', 'text': 'fixture'},
            ],
          }),
        ),
      ),
      null,
    );
  }
}

void main() {
  test('both built-in prompts match the approved document exactly', () {
    final document = File('../docs/AI_PROMPTS.md').readAsStringSync();
    final blocks = RegExp(r'```text\n([\s\S]*?)\n```')
        .allMatches(document)
        .map((m) => m.group(1))
        .toList();
    expect(blocks, [AiPrompts.text, AiPrompts.vision]);
    expect(AiConfig.fromJson({'prompt': 'OLD CUSTOM'}).prompt, AiPrompts.text);
    expect(
      const AiConfig(prompt: 'OLD CUSTOM').toJson()['prompt'],
      AiPrompts.text,
    );
  });

  test(
    'both protocols choose built-in text or image system automatically',
    () async {
      final http = PromptHttp();
      final service = AiService(http: http);
      addTearDown(service.close);
      for (final protocol in ['OpenAI 兼容', 'Anthropic']) {
        for (final image in [
          null,
          Uint8List.fromList([1, 2]),
        ]) {
          await service.complete(
            AiConfig(
              apiKey: 'FICTIONAL',
              protocol: protocol,
              prompt: 'OLD CUSTOM',
            ),
            '虚构输入',
            image: image,
          );
          final system = protocol == 'Anthropic'
              ? http.body['system']
              : http.body['messages'][0]['content'];
          expect(system, image == null ? AiPrompts.text : AiPrompts.vision);
          expect(jsonEncode(http.body), isNot(contains('OLD CUSTOM')));
        }
      }
    },
  );

  test(
    'daily encrypted settings purge old context and migrate only prompts',
    () async {
      final fixture = await makeTestVault();
      addTearDown(fixture.dispose);
      final vault = fixture.controller.repository!;
      var now = DateTime(2026, 11, 21, 9);
      final service = WorkspaceService();
      addTearDown(service.close);
      final workspace = AiWorkspace(vault, service, now: () => now);
      vault.updateSettings({
        'aiDay': '2026-11-20',
        'aiHistory': ['OLD BODY'],
        'aiContext': ['OLD CONTEXT'],
        'aiAudit': [
          {'type': 'old'},
        ],
        'textConfig': {
          'model': 'UNCHANGED',
          'apiKey': 'FICTIONAL',
          'prompt': 'OLD',
        },
        'visionConfig': {'baseUrl': 'https://example.invalid', 'prompt': 'OLD'},
      });
      expect(workspace.prepare(), isTrue);
      expect(vault.settings['aiContext'], isEmpty);
      expect(vault.settings['aiHistory'], isEmpty);
      expect(vault.settings['aiAudit'], isEmpty);
      expect((vault.settings['textConfig'] as Map)['model'], 'UNCHANGED');
      expect(
        (vault.settings['visionConfig'] as Map)['prompt'],
        AiPrompts.vision,
      );
      workspace.record('search');
      expect(workspace.prepare(), isFalse);
      expect(vault.settings['aiAudit'], hasLength(1));
      now = now.add(const Duration(days: 1));
      expect(workspace.prepare(), isTrue);
      expect(vault.settings['aiAudit'], isEmpty);
      await fixture.restart();
      expect(fixture.controller.repository!.settings['aiHistory'], isEmpty);
    },
  );

  test('workspace validates IDs structure templates Chinese reasons and preserves values', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    final item = fixture.controller.repository!.items.first;
    Map<String, dynamic> suggestion() => {
      'id': item.id,
      'title': '虚构新名称',
      'template': item.templateSpec.id,
      'tags': ['待核对'],
      'reason': '需 Boss 核对名称',
    };
    final result = AiWorkspaceResult.parse(
      jsonEncode({
        'matches': [item.id],
        'suggestions': [suggestion()],
      }),
      [item],
    );
    expect(result.matches.single, same(item));
    expect(result.proposals.single.item.fields, item.displayFields);
    expect(result.proposals.single.item.id, item.id);
    for (final row in [
      {...suggestion(), 'id': 'missing'},
      {...suggestion(), 'template': 'not-a-template'},
      {...suggestion(), 'reason': 'unconfirmed'},
      {
        ...suggestion(),
        'fields': {'密码': 'invented'},
      },
      {
        ...suggestion(),
        'title': item.displayFields['密码'] ?? 'DEMO-ONLY-NOT-A-SECRET',
      },
    ]) {
      expect(
        () => AiWorkspaceResult.parse(
          jsonEncode({
            'matches': [],
            'suggestions': [row],
          }),
          [item],
        ),
        throwsA(isA<ServiceFailure>()),
      );
    }
  });

  test('workspace sees complete vault only on request and aborts results after lock', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    final vault = fixture.controller.repository!;
    final scope = vault.items;
    final service = WorkspaceService();
    addTearDown(service.close);
    final workspace = AiWorkspace(vault, service);
    expect(service.requests, isEmpty);
    service.response = jsonEncode({
      'matches': [scope.first.id],
      'suggestions': [],
    });
    final result = await workspace.run(
      const AiConfig(),
      AiTask.search,
      '设计账号',
      scope,
    );
    expect(result.matches.single.id, scope.first.id);
    for (final item in scope) {
      expect(service.requests.single, contains(item.id));
      for (final value in item.fields.values.where((v) => v.isNotEmpty)) {
        expect(service.requests.single, contains(value));
      }
    }
    expect(vault.byId(scope.first.id).title, scope.first.title);
    service.onRequest = fixture.controller.lock;
    await expectLater(
      workspace.run(const AiConfig(), AiTask.search, '账号', scope),
      throwsA(anything),
    );
  });

  test('incoming confidence and AI merge retain known fields source and unclassified text', () {
    final plain = {
      'text': '用户名: fixture\n密码: DEMO-ONLY\nhttps://example.invalid',
    };
    final known = buildIncomingDraft(plain, 'new');
    expect(incomingNeedsAi(plain, known), isFalse);
    final source = {
      'text': '乱序虚构资料',
      'package': 'invalid.fixture',
      'sourceApp': '虚构应用',
    };
    final unknown = buildIncomingDraft(source, 'new');
    expect(incomingNeedsAi(source, unknown), isTrue);
    final suggested = AiDraft.parse(
      '{"title":"虚构账户","kind":"account","fields":{"用户名":"fixture","未知项":"原值"}}',
    ).item('new');
    expect(suggested.fields['账号'], 'fixture');
    expect(suggested.fields['备注'], contains('需 Boss 核对'));
    final merged = mergeAiDraft(unknown, suggested, raw: source['text']!);
    expect(merged.displayFields['应用包名'], 'invalid.fixture');
    expect(merged.fields.values, contains('乱序虚构资料'));
    expect(merged.fields['未知项'], '原值');
    expect(mergeAiDraft(known, suggested).fields['密码'], 'DEMO-ONLY');
  });

  test('local password check ignores non-password secrets and never returns secret values', () {
    VaultItem item(String id, String password) => VaultItem(
      id: id,
      title: id,
      kind: ItemKind.account,
      fields: {'密码': password},
    );
    final issues = passwordHealth([
      item('a', 'DEMO'),
      item('b', 'DEMO'),
      item('c', 'DEMO-UNIQUE-LONG-1234'),
      item('d', 'short'),
      const VaultItem(
        id: 'card',
        title: '虚构卡',
        kind: ItemKind.finance,
        fields: {'卡号': '1234'},
      ),
    ]);
    expect(issues.map((i) => i.item.id), ['a', 'b', 'd']);
    expect(issues.where((i) => i.reused).length, 2);
  });
}
