import '../localization.dart';

import 'dart:async';
import 'dart:convert';

import 'package:enough_mail/enough_mail.dart';

import 'secure_http.dart';

class MailAccount {
  const MailAccount({
    required this.id,
    required this.provider,
    required this.email,
    this.authorization = '',
  });
  final String id, provider, email, authorization;
  Map<String, dynamic> toJson() => {
    'id': id,
    'provider': provider,
    'email': email,
    'authorization': authorization,
  };
  factory MailAccount.fromJson(Map<String, dynamic> value) => MailAccount(
    id: value['id'] as String,
    provider: value['provider'] as String,
    email: value['email'] as String,
    authorization: value['authorization'] as String? ?? '',
  );
}

class SecurityMail {
  String get categoryLabel => switch (category) {
    '验证码' => copy.mailCategoryCode,
    '密码重置' => copy.mailCategoryReset,
    '注册成功' => copy.mailCategoryWelcome,
    '安全提醒' => copy.mailCategoryNotice,
    _ => category,
  };

  const SecurityMail({
    required this.id,
    required this.account,
    required this.sender,
    required this.subject,
    required this.received,
    required this.text,
    this.code,
    this.category = '安全提醒',
    this.links = const [],
  });
  final String id, account, sender, subject, text, category;
  final DateTime received;
  final String? code;
  final List<String> links;
  bool get expired =>
      DateTime.now().difference(received) > const Duration(minutes: 10);
}

abstract final class MailRules {
  static String clean(String text) => text
      .replaceAll(
        RegExp(r'<(script|style)\b[^>]*>[\s\S]*?</\1>', caseSensitive: false),
        ' ',
      )
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  static SecurityMail? parse({
    required String id,
    required String account,
    required String sender,
    required String subject,
    required DateTime received,
    required String body,
  }) {
    final plain = clean(
      body.length > 131072 ? body.substring(0, 131072) : body,
    );
    final combined = '$subject $plain';
    final relevant = RegExp(
      r'验证码|校验码|动态码|重置|异常登录|安全提醒|注册成功|验证|verification|verify|one.time|security|reset|sign.in|welcome|otp',
      caseSensitive: false,
    );
    if (!relevant.hasMatch(combined)) return null;
    final codePattern = RegExp(
      r'(?:验证码|校验码|动态码|verification\s*code|security\s*code|one.time\s*(?:password|code)|OTP|code)[^\dA-Z]{0,24}(?=[A-Z0-9]{0,7}\d)([A-Z0-9]{4,8})(?![A-Z0-9])',
      caseSensitive: false,
    );
    final matches = codePattern
        .allMatches(combined)
        .map((m) => m.group(1)!)
        .where((v) => RegExp(r'\d').hasMatch(v))
        .toSet();
    final reverse = RegExp(
      r'(?<!\d)(\d{4,8})(?!\d)[^\d]{0,20}(?:is your|是你的|是您的)',
      caseSensitive: false,
    ).firstMatch(combined)?.group(1);
    if (reverse != null) matches.add(reverse);
    final code = matches.length == 1 ? matches.single : null;
    final category =
        RegExp(r'reset|重置', caseSensitive: false).hasMatch(combined)
        ? '密码重置'
        : RegExp(r'welcome|注册成功', caseSensitive: false).hasMatch(combined)
        ? '注册成功'
        : code != null
        ? '验证码'
        : '安全提醒';
    final links = RegExp(r'https://[^\s<>"\x27]+', caseSensitive: false)
        .allMatches(body)
        .map((m) => m.group(0)!)
        .where((v) => Uri.tryParse(v)?.host.isNotEmpty ?? false)
        .take(5)
        .toList();
    return SecurityMail(
      id: id,
      account: account,
      sender: sender,
      subject: subject,
      received: received,
      text: plain.length > 2000 ? plain.substring(0, 2000) : plain,
      code: code,
      category: category,
      links: links,
    );
  }
}

class MailService {
  final SecureHttp http = SecureHttp();
  final List<ImapClient> _imap = [];
  bool _closed = false;
  Future<List<SecurityMail>> gmail(MailAccount account, String token) async {
    if (_closed) throw ServiceFailure(copy.mailErrorSessionEnded);
    final headers = {'Authorization': 'Bearer $token'};
    final profile = await http.request(
      'GET',
      Uri.https('gmail.googleapis.com', '/gmail/v1/users/me/profile'),
      headers: headers,
    );
    if (profile.status != 200 ||
        (profile.json()['emailAddress'] as String? ?? '').toLowerCase() !=
            account.email.toLowerCase()) {
      throw ServiceFailure(copy.mailErrorAccountMismatch);
    }
    final uri = Uri.https(
      'gmail.googleapis.com',
      '/gmail/v1/users/me/messages',
      {'maxResults': '30', 'q': 'in:inbox newer_than:2d'},
    );
    final list = await http.request('GET', uri, headers: headers);
    if (list.status != 200) {
      throw ServiceFailure(copy.mailErrorGmailRead((list.status).toString()));
    }
    final result = <SecurityMail>[];
    for (final entry in list.json()['messages'] as List? ?? []) {
      if (_closed) break;
      final id = entry['id'] as String;
      if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id)) continue;
      final data = await http.request(
        'GET',
        Uri.https('gmail.googleapis.com', '/gmail/v1/users/me/messages/$id', {
          'format': 'full',
        }),
        headers: headers,
        maxBytes: 1024 * 1024,
      );
      if (data.status != 200) continue;
      final message = data.json();
      final payload = Map<String, dynamic>.from(message['payload'] as Map);
      final values = <String, String>{
        for (final h in payload['headers'] as List? ?? [])
          (h['name'] as String).toLowerCase(): h['value'] as String,
      };
      final body = StringBuffer();
      void visit(Map<String, dynamic> part, int depth) {
        if (depth > 12 || body.length > 131072) return;
        if (['text/plain', 'text/html'].contains(part['mimeType'])) {
          final encoded = (part['body'] as Map?)?['data'] as String?;
          if (encoded != null && encoded.length < 180000) {
            try {
              body.writeln(
                utf8.decode(
                  base64Url.decode(base64Url.normalize(encoded)),
                  allowMalformed: true,
                ),
              );
            } catch (_) {
              /* ignore malformed MIME part */
            }
          }
        }
        for (final child in part['parts'] as List? ?? []) {
          visit(Map<String, dynamic>.from(child as Map), depth + 1);
        }
      }

      visit(payload, 0);
      final parsed = MailRules.parse(
        id: id,
        account: account.email,
        sender: values['from'] ?? '',
        subject: values['subject'] ?? copy.mailNoSubject,
        received: DateTime.fromMillisecondsSinceEpoch(
          int.parse(message['internalDate'] as String),
          isUtc: true,
        ),
        body: body.toString(),
      );
      if (parsed != null) result.add(parsed);
    }
    return result;
  }

  Future<List<SecurityMail>> qq(MailAccount account) async {
    if (_closed) throw ServiceFailure(copy.mailErrorSessionEnded);
    final client = ImapClient(isLogEnabled: false);
    _imap.add(client);
    try {
      return await (() async {
        await client.connectToServer('imap.qq.com', 993, isSecure: true);
        await client.login(account.email, account.authorization);
        final box = await client.examineMailbox(
          Mailbox(
            encodedName: 'INBOX',
            encodedPath: 'INBOX',
            flags: [],
            pathSeparator: '/',
          ),
        );
        if (box.messagesExists == 0) return <SecurityMail>[];
        final fetched = await client.fetchRecentMessages(
          messageCount: 29,
          criteria: '(UID INTERNALDATE BODY.PEEK[]<0.131072>)',
          responseTimeout: const Duration(seconds: 25),
        );
        final result = <SecurityMail>[];
        for (final message in fetched.messages) {
          final received = message.internalDate == null
              ? message.decodeDate()
              : DateCodec.decodeDate(
                      message.internalDate!.replaceAll('-', ' '),
                    ) ??
                    message.decodeDate();
          if (received == null ||
              DateTime.now().difference(received) > const Duration(days: 2)) {
            continue;
          }
          final parsed = MailRules.parse(
            id: '${message.uid}',
            account: account.email,
            sender: message.from?.map((v) => v.email).join(', ') ?? '',
            subject: message.decodeSubject() ?? copy.mailNoSubject,
            received: received,
            body:
                message.decodeTextPlainPart() ??
                message.decodeTextHtmlPart() ??
                '',
          );
          if (parsed != null) result.add(parsed);
        }
        return result;
      })().timeout(const Duration(seconds: 60));
    } catch (_) {
      throw ServiceFailure(copy.mailErrorQqConnection);
    } finally {
      _imap.remove(client);
      try {
        await client.disconnect();
      } catch (_) {}
    }
  }

  void close() {
    _closed = true;
    http.close();
    for (final client in _imap) {
      unawaited(client.disconnect().catchError((Object _) {}));
    }
    _imap.clear();
  }
}
