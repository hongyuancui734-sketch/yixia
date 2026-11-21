import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/domain/templates.dart';
import 'package:yixia/features/template_field.dart';
import 'package:yixia/l10n/app_localizations.dart';
import 'package:yixia/vault_application.dart';

import 'support/test_vault.dart';

// 配置回归：普通正文字段不得关闭输入法学习/纠错/建议——这三个开关被关掉时
// Gboard 会进入无痕/无建议模式，用户真机上出现过中文无法输入。
// 唯一例外是主密码框（unlock.dart），保留关闭。
void main() {
  testWidgets('template prose field keeps IME learning and suggestions on', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('zh'),
        home: Scaffold(
          body: TemplateField(
            spec: const FieldSpec('备注', type: FieldType.multiline),
            controller: controller,
            sensitive: false,
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byType(TextFormField),
        matching: find.byType(TextField),
      ),
    );
    expect(field.autocorrect, isTrue);
    expect(field.enableSuggestions, isTrue);
    expect(field.enableIMEPersonalizedLearning, isTrue);
  });

  testWidgets('template secret field keeps autocorrect and suggestions off', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('zh'),
        home: Scaffold(
          body: TemplateField(
            spec: const FieldSpec('密码', type: FieldType.password),
            controller: controller,
            sensitive: true,
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byType(TextFormField),
        matching: find.byType(TextField),
      ),
    );
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
  });

  testWidgets('AI input and library search keep IME flags on', (tester) async {
    final fixture = (await tester.runAsync(() => makeTestVault()))!;
    addTearDown(fixture.dispose);
    await tester.pumpWidget(VaultApplication(controller: fixture.controller));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('助手'),
      ),
    );
    await tester.pumpAndSettle();
    final aiField = tester.widget<TextField>(
      find.byWidgetPredicate((w) => w is TextField && w.maxLength == 30000),
    );
    // 未指定（null）＝走平台默认开启；只有被显式关掉（false）才算回归。
    expect(aiField.autocorrect, isNot(false));
    expect(aiField.enableSuggestions, isNot(false));
    expect(aiField.enableIMEPersonalizedLearning, isNot(false));

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('资料库'),
      ),
    );
    await tester.pumpAndSettle();
    final search = tester.widget<TextField>(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == '搜索名称、账号或标签',
      ),
    );
    expect(search.autocorrect, isNot(false));
    expect(search.enableSuggestions, isNot(false));
    expect(search.enableIMEPersonalizedLearning, isNot(false));
  });

  testWidgets('master password field keeps IME learning off (exception)', (
    tester,
  ) async {
    final fixture = (await tester.runAsync(
      () => makeTestVault(locked: true),
    ))!;
    addTearDown(fixture.dispose);
    await tester.pumpWidget(VaultApplication(controller: fixture.controller));
    await tester.pumpAndSettle();
    final fields = tester
        .widgetList<TextField>(
          find.byWidgetPredicate((w) => w is TextField && w.obscureText),
        )
        .toList();
    expect(fields, isNotEmpty);
    for (final field in fields) {
      expect(field.enableIMEPersonalizedLearning, isFalse);
    }
  });
}
