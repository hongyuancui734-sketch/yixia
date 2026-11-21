import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/features/editor.dart';
import 'package:yixia/localization.dart';

void main() {
  Widget editor({
    Map<String, dynamic> settings = const {},
    ValueChanged<Map<String, dynamic>>? remember,
  }) => MaterialApp(
    locale: AppLocalization.locale,
    localizationsDelegates: AppLocalization.localizationsDelegates,
    supportedLocales: AppLocalization.supportedLocales,
    home: Scaffold(
      body: SingleChildScrollView(
        child: EditorPage(
          item: const VaultItem(
            id: 'draft',
            title: '虚构登录',
            kind: ItemKind.account,
            template: 'web_account',
            fields: {},
          ),
          isDraft: true,
          generatorSettings: settings,
          rememberGenerator: remember,
          save: (_) {},
          back: () {},
          newId: () => 'new',
        ),
      ),
    ),
  );
  testWidgets('invalid save scrolls and focuses the first required field', (
    tester,
  ) async {
    await tester.pumpWidget(editor());
    await tester.ensureVisible(find.text('预览并确认保存'));
    await tester.tap(find.text('预览并确认保存'));
    await tester.pumpAndSettle();
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    final invalid = fields.where((field) => field.focusNode?.hasFocus == true);
    expect(invalid, hasLength(1));
    expect(invalid.single.decoration?.labelText, '账号');
  });
  testWidgets('generator restores settings and remembers preferences only', (
    tester,
  ) async {
    Map<String, dynamic>? remembered;
    await tester.pumpWidget(
      editor(
        settings: {'length': 32, 'symbols': false},
        remember: (v) => remembered = v,
      ),
    );
    await tester.ensureVisible(find.byIcon(Icons.casino_outlined));
    await tester.tap(find.byIcon(Icons.casino_outlined));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(find.byType(Slider)).value, 32);
    await tester.tap(find.widgetWithText(FilledButton, '生成密码'));
    await tester.pumpAndSettle();
    expect(remembered?['length'], 32);
    expect(remembered?['symbols'], false);
    final password = tester
        .widgetList<TextField>(find.byType(TextField))
        .firstWhere((v) => v.decoration?.labelText == '密码');
    expect(password.controller!.text.length, 32);
    expect(remembered!.values, isNot(contains(password.controller!.text)));
  });
}
