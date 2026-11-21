import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/services/ai_service.dart';
import 'package:yixia/services/secure_http.dart';

class FakeHttp extends SecureHttp {
  Map<String, dynamic>? sent;
  Uri? url;
  int status = 200;
  @override
  Future<HttpResult> request(
    String method,
    Uri uri, {
    Map<String, String> headers = const {},
    List<int>? body,
    int maxBytes = 4194304,
  }) async {
    sent = jsonDecode(utf8.decode(body!)) as Map<String, dynamic>;
    url = uri;
    return HttpResult(
      status,
      Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': '{"title":"虚构卡","kind":"identity","fields":{"证件号码":"DEMO-1234"},"tags":["测试"]}',
                },
              },
            ],
          }),
        ),
      ),
      null,
    );
  }
}

void main() {
  test(
    'AI sends only explicit input and validates draft without writing vault',
    () async {
      final http = FakeHttp();
      final service = AiService(http: http);
      addTearDown(service.close);
      final draft = await service.extract(
        const AiConfig(apiKey: 'FICTIONAL-TEST-KEY'),
        'FICTIONAL INPUT',
      );
      expect(draft.fields['证件号码'], 'DEMO-1234');
      expect(
        http.url.toString(),
        'https://ark.cn-beijing.volces.com/api/plan/v3/chat/completions',
      );
      expect(http.sent!['model'], 'doubao-seed-2-1-pro-260915');
      expect(http.sent!['messages'], hasLength(2));
      expect(jsonEncode(http.sent).contains('FICTIONAL-TEST-KEY'), isFalse);
    },
  );
  test('vision sends actual image content with configured model', () async {
    final http = FakeHttp();
    final service = AiService(http: http);
    addTearDown(service.close);
    await service.extract(
      const AiConfig(apiKey: 'FICTIONAL', model: 'configured-vision'),
      'fixture',
      image: Uint8List.fromList([1, 2, 3]),
      mime: 'image/png',
    );
    expect(http.sent!['model'], 'configured-vision');
    expect(
      http.sent!['messages'][1]['content'][1]['image_url']['url'],
      'data:image/png;base64,AQID',
    );
  });
  test('untrusted responses and unsafe endpoints fail closed', () async {
    for (final raw in [
      'null',
      '{"title":"x","kind":"deleteAll","fields":{}}',
      '{"title":"x","kind":"account","fields":{"密码":123}}',
    ]) {
      expect(() => AiDraft.parse(raw), throwsA(isA<ServiceFailure>()));
    }
    for (final url in [
      'http://example.invalid',
      'https://user:pass@example.invalid',
      'file:///etc/passwd',
    ]) {
      expect(() => SecureHttp.endpoint(url), throwsA(isA<ServiceFailure>()));
    }
    final http = FakeHttp()..status = 401;
    final service = AiService(http: http);
    addTearDown(service.close);
    await expectLater(
      service.complete(const AiConfig(apiKey: 'FICTIONAL-SECRET'), 'fixture'),
      throwsA(
        isA<ServiceFailure>().having(
          (e) => e.message,
          'safe error',
          isNot(contains('SECRET')),
        ),
      ),
    );
  });
}
