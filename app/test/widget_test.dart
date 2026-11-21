import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/vault_application.dart';

import 'support/test_vault.dart';

import 'package:yixia/features/editor.dart';
import 'package:yixia/features/settings.dart';
import 'package:yixia/design/theme.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/services/ai_prompts.dart';

Future<void> launch(
  WidgetTester tester, {
  String page = 'home',
  Size size = const Size(430, 1000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final fixture = (await tester.runAsync(() => makeTestVault()))!;
  addTearDown(fixture.dispose);
  await tester.pumpWidget(
    VaultApplication(controller: fixture.controller, initialPage: page),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home navigation and unified local search', (tester) async {
    await launch(tester);
    expect(find.text('已加密'), findsWidgets);
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.dark,
    );
    await tester.enterText(find.byType(TextField), 'Figma');
    await tester.tap(find.byTooltip('提交智能输入'));
    await tester.pumpAndSettle();
    expect(find.text('Figma · 设计空间'), findsOneWidget);
    expect(find.text('家里的 Wi-Fi'), findsNothing);
    await tester.tap(find.text('Figma · 设计空间'));
    await tester.pumpAndSettle();
    expect(find.text('资料详情'), findsOneWidget);
    expect(find.text('DEMO-ONLY-NOT-A-SECRET'), findsNothing);
    await tester.tap(find.byTooltip('显示密码'));
    await tester.pumpAndSettle();
    expect(find.text('DEMO-ONLY-NOT-A-SECRET'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('library filter and genuine empty results', (tester) async {
    await launch(tester, page: 'library');
    await tester.enterText(find.byType(TextField), 'no-such-demo');
    await tester.pumpAndSettle();
    expect(find.text('还没有找到资料'), findsOneWidget);
    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pumpAndSettle();
    expect(find.text('Figma · 设计空间'), findsOneWidget);
    await tester.ensureVisible(find.text('界面状态预览'));
    await tester.tap(find.text('界面状态预览'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('错误'));
    await tester.tap(find.text('错误'));
    await tester.pumpAndSettle();
    expect(find.text('暂时无法读取资料'), findsOneWidget);
    await tester.ensureVisible(find.text('重新加载'));
    await tester.tap(find.text('重新加载'));
    await tester.pumpAndSettle();
    expect(find.text('Figma · 设计空间'), findsOneWidget);
  });
  testWidgets(
    'editor requires title and explicit confirmation; cancel never saves',
    (tester) async {
      tester.view.physicalSize = const Size(600, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      VaultItem? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark),
          home: Scaffold(
            body: SingleChildScrollView(
              child: EditorPage(
                save: (v) => saved = v,
                back: () {},
                newId: () => '00000000000000000000000000000009',
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('自定义'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('预览并确认保存'));
      await tester.pumpAndSettle();
      expect(find.text('请填写资料名称'), findsOneWidget);
      expect(saved, isNull);
      await tester.enterText(find.byType(TextFormField).first, '测试资料');
      await tester.tap(find.text('预览并确认保存'));
      await tester.pumpAndSettle();
      expect(saved, isNull);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(saved, isNull);
      await tester.tap(find.text('预览并确认保存'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认保存'));
      await tester.pumpAndSettle();
      expect(saved?.title, '测试资料');
    },
  );
  testWidgets(
    'bank template defaults groups and saves digits after confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(600, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      VaultItem? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark),
          home: Scaffold(
            body: SingleChildScrollView(
              child: EditorPage(
                save: (value) => saved = value,
                back: () {},
                newId: () => 'fictional-bank',
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('银行卡'));
      await tester.pumpAndSettle();
      expect(find.text('借记卡'), findsOneWidget);
      expect(find.text('更多字段'), findsOneWidget);
      Finder input(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      await tester.enterText(input('开户银行'), '虚构测试银行');
      await tester.enterText(input('卡号'), '4111111111111111');
      expect(
        tester.widget<TextField>(input('卡号')).controller!.text,
        '4111 1111 1111 1111',
      );
      await tester.ensureVisible(find.text('预览并确认保存'));
      await tester.tap(find.text('预览并确认保存'));
      await tester.pumpAndSettle();
      expect(saved, isNull);
      await tester.tap(find.text('确认保存'));
      await tester.pumpAndSettle();
      expect(saved?.template, 'bank_card');
      expect(saved?.fields['卡号'], '4111111111111111');
      expect(saved?.fields['卡种'], '借记卡');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('loading state can return to the intact library', (tester) async {
    await launch(tester, page: 'library');
    await tester.ensureVisible(find.text('界面状态预览'));
    await tester.tap(find.text('界面状态预览'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('加载'));
    await tester.tap(find.text('加载'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('正在读取资料'), findsOneWidget);
    await tester.ensureVisible(find.text('正常'));
    await tester.tap(find.text('正常'));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Figma · 设计空间'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'model prompts are built in without editors; configurations persist encrypted',
    (tester) async {
      final fixture = (await tester.runAsync(() => makeTestVault()))!;
      addTearDown(fixture.dispose);
      final prefs = ModelPreferences(fixture.controller.repository);
      expect(prefs.vault!.settings['textConfig'], isNull);
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark),
          home: Scaffold(
            body: SingleChildScrollView(child: ModelPage(preferences: prefs)),
          ),
        ),
      );
      expect(find.text('图片识别模型'), findsNothing);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.text('图片识别模型'), findsOneWidget);
      await tester.tap(find.text('加密保存配置'));
      await tester.pumpAndSettle();
      expect(prefs.vault!.settings['separateVision'], isTrue);
      expect(prefs.vault!.settings['textConfig']['prompt'], AiPrompts.text);
      expect(prefs.vault!.settings['visionConfig']['prompt'], AiPrompts.vision);
      expect(find.byType(TextField), findsNWidgets(6));
    },
  );
  testWidgets('light theme can be selected', (tester) async {
    await launch(tester, page: 'settings');
    await tester.ensureVisible(find.text('浅色外观'));
    await tester.tap(find.text('浅色外观'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.light,
    );
  });

  testWidgets('edit then restore and delete require confirmation', (
    tester,
  ) async {
    await launch(tester, page: 'detail', size: const Size(430, 1400));
    await tester.tap(find.text('编辑资料'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '更新后的演示资料');
    await tester.ensureVisible(find.text('预览并确认保存'));
    await tester.tap(find.text('预览并确认保存'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认保存'));
    await tester.pumpAndSettle();
    expect(find.text('更新后的演示资料'), findsOneWidget);
    await tester.tap(find.byTooltip('查看修改历史'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认恢复此版本'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认恢复'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('返回详情'));
    await tester.pumpAndSettle();
    expect(find.text('Figma · 设计空间'), findsOneWidget);
    await tester.ensureVisible(find.text('删除资料'));
    await tester.tap(find.text('删除资料'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('Figma · 设计空间'), findsOneWidget);
    await tester.tap(find.text('删除资料'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(find.text('私人资料库'), findsOneWidget);
    expect(find.text('Figma · 设计空间'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('custom field bottom sheet adds a usable input', (tester) async {
    await launch(tester, page: 'new', size: const Size(430, 1400));
    await tester.tap(find.text('自定义'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加自定义字段'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '字段名称'), '备用说明');
    await tester.tap(find.text('添加字段'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '备用说明'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final size in [const Size(1024, 600), const Size(1440, 700)]) {
    testWidgets('short desktop layout $size scrolls independently', (
      tester,
    ) async {
      await launch(tester, size: size);
      expect(tester.takeException(), isNull);
    });
  }
  for (final page in ['home', 'library', 'detail']) {
    testWidgets('large text $page', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await launch(tester, page: page, size: const Size(360, 900));
      expect(tester.takeException(), isNull);
    });
  }
  for (final page in [
    'home',
    'library',
    'detail',
    'new',
    'assistant',
    'security',
    'tasks',
    'models',
    'mail',
    'settings',
    'history',
    'image',
  ]) {
    testWidgets('page $page renders at 360px without layout exceptions', (
      tester,
    ) async {
      await launch(tester, page: page, size: const Size(360, 800));
      expect(tester.takeException(), isNull);
      expect(find.byType(Scaffold), findsOneWidget);
    });
  }
}
