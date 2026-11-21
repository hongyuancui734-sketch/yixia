@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/vault_application.dart';
import 'package:yixia/application/vault_controller.dart';

import 'support/test_vault.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(loadAppFonts);
  for (final shot in [
    '17_setup_password',
    '18_unlock',
    '19_security_settings',
    '20_first_vault',
    '21_history_compare',
  ]) {
    testWidgets('screenshot $shot', (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = (await tester.runAsync(
        () => makeTestVault(
          setup: shot.contains('setup'),
          locked: shot.contains('unlock'),
          seeded: !shot.contains('first'),
        ),
      ))!;
      addTearDown(fixture.dispose);
      if (shot.contains('history')) {
        final repo = fixture.controller.repository!;
        repo.save(
          repo.items.first.copy(
            fields: const {
              '账号': 'fixture@example.invalid',
              '密码': 'FICTIONAL-REVISED',
            },
          ),
        );
      }
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('capture'),
          child: ScreenshotApp(
            controller: fixture.controller,
            initialPage: shot.contains('settings')
                ? 'settings'
                : shot.contains('history')
                ? 'history'
                : 'home',
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (shot.contains('history')) {
        await tester.tap(find.text('查看字段对比'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('capture')),
        matchesGoldenFile('../../deliver/screenshots/$shot.png'),
      );
    });
  }
  final shots = <(String, String, Size)>[
    ('01_home_mobile', 'home', const Size(430, 1080)),
    ('02_library_mobile', 'library', const Size(430, 1080)),
    ('03_detail_mobile', 'detail', const Size(430, 1120)),
    ('04_home_desktop', 'home', const Size(1440, 1080)),
    ('05_security_mobile', 'security', const Size(430, 1000)),
    ('06_editor_mobile', 'new', const Size(430, 1120)),
    ('07_models_mobile', 'models', const Size(430, 1500)),
    ('22_assistant', 'assistant', const Size(430, 1200)),
    ('23_mail_config', 'mail', const Size(430, 1350)),
    ('24_encrypted_backup', 'backup', const Size(430, 1500)),
  ];
  for (final shot in [
    ('13_home_text130', const Size(360, 1080), 1.3),
    ('14_home_text200', const Size(360, 1200), 2.0),
    ('15_home_narrow_text160', const Size(320, 1080), 1.6),
  ]) {
    testWidgets('screenshot ${shot.$1}', (tester) async {
      tester.view.physicalSize = shot.$2;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = shot.$3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final fixture = (await tester.runAsync(() => makeTestVault()))!;
      addTearDown(fixture.dispose);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('capture'),
          child: ScreenshotApp(controller: fixture.controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('capture')),
        matchesGoldenFile('../../deliver/screenshots/${shot.$1}.png'),
      );
    });
  }
  for (final shot in shots) {
    testWidgets('screenshot ${shot.$1}', (tester) async {
      tester.view.physicalSize = shot.$3;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = (await tester.runAsync(() => makeTestVault()))!;
      addTearDown(fixture.dispose);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('capture'),
          child: ScreenshotApp(
            controller: fixture.controller,
            initialPage: shot.$2,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('capture')),
        matchesGoldenFile('../../deliver/screenshots/${shot.$1}.png'),
      );
    });
  }
  for (final shot in [
    '08_empty_mobile',
    '09_error_mobile',
    '10_confirm_mobile',
    '11_light_mobile',
    '12_field_sheet_mobile',
    '16_loading_mobile',
  ]) {
    testWidgets('screenshot $shot', (tester) async {
      tester.view.physicalSize = const Size(430, 1080);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final page = shot.contains('confirm')
          ? 'detail'
          : shot.contains('light')
          ? 'settings'
          : shot.contains('sheet')
          ? 'new'
          : 'library';
      final fixture = (await tester.runAsync(() => makeTestVault()))!;
      addTearDown(fixture.dispose);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('capture'),
          child: ScreenshotApp(
            controller: fixture.controller,
            initialPage: page,
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (shot.contains('empty')) {
        await tester.enterText(find.byType(TextField), '未找到的资料');
      } else if (shot.contains('error') || shot.contains('loading')) {
        final loading = shot.contains('loading');
        await tester.ensureVisible(find.text('界面状态预览'));
        await tester.tap(find.text('界面状态预览'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(loading ? '加载' : '错误'));
        await tester.tap(find.text(loading ? '加载' : '错误'));
        await tester.pump();
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
      } else if (shot.contains('confirm')) {
        await tester.ensureVisible(find.text('删除资料'));
        await tester.tap(find.text('删除资料'));
      } else if (shot.contains('light')) {
        await tester.ensureVisible(find.text('浅色外观'));
        await tester.tap(find.text('浅色外观'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('首页'));
      } else {
        await tester.tap(find.text('网站/应用账号'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('添加自定义字段'));
        await tester.tap(find.text('添加自定义字段'));
      }
      if (shot.contains('loading')) {
        // Capture a deterministic frame of the indeterminate progress ring.
        await tester.pump(const Duration(milliseconds: 200));
      } else {
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('capture')),
        matchesGoldenFile('../../deliver/screenshots/$shot.png'),
      );
    });
  }
}

class ScreenshotApp extends StatelessWidget {
  const ScreenshotApp({super.key, required this.controller, this.initialPage});
  final VaultController controller;
  final String? initialPage;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      fit: StackFit.expand,
      children: [
        VaultApplication(controller: controller, initialPage: initialPage),
        const Positioned(
          top: 1,
          right: 6,
          child: Text(
            '测试截图 · 全部资料为虚构',
            style: TextStyle(
              fontFamily: 'NotoSansSC',
              fontSize: 8,
              color: Color(0xFFE0AE79),
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ],
    ),
  );
}
