import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/services/mail_service.dart';

SecurityMail? parse(String body, {String subject = '虚构验证码', DateTime? date}) =>
    MailRules.parse(
      id: 'fixture',
      account: 'fixture@example.invalid',
      sender: 'service@example.invalid',
      subject: subject,
      received: date ?? DateTime.now(),
      body: body,
    );
void main() {
  test(
    'extract Chinese, English, HTML, alphanumeric and preserve leading zero',
    () {
      expect(parse('您的验证码是 001234，请勿泄露。')?.code, '001234');
      expect(parse('Your verification code: 442211')?.code, '442211');
      expect(parse('<div>验证码 <b>123456</b></div>')?.code, '123456');
      expect(parse('Code: A1B2C3')?.code, 'A1B2C3');
      expect(parse('123456 is your one-time password')?.code, '123456');
    },
  );
  test('ambiguous codes are not guessed and unrelated numbers excluded', () {
    expect(parse('验证码 123456，备用验证码 654321')?.code, isNull);
    expect(parse('订单金额 123456', subject: '订单收据'), isNull);
    expect(parse('security update from 2026')?.code, isNull);
  });
  test('expiry and security categories; remote HTML never executed', () {
    expect(
      parse(
        '验证码 123456',
        date: DateTime.now().subtract(const Duration(minutes: 11)),
      )?.expired,
      isTrue,
    );
    expect(
      parse(
        '点击链接重置密码 https://example.invalid/reset',
        subject: '密码重置',
      )?.category,
      '密码重置',
    );
    expect(parse('注册成功，欢迎使用', subject: '注册成功')?.category, '注册成功');
    expect(MailRules.clean('<script>danger()</script><p>safe</p>'), 'safe');
  });
}
