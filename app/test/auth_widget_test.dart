import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/application/vault_controller.dart';
import 'package:yixia/vault_application.dart';

import 'support/test_vault.dart';

Future<TestVault> mountVault(
  WidgetTester tester, {
  bool setup = false,
  String? page,
}) async {
  final fixture = (await tester.runAsync(() => makeTestVault(setup: setup)))!;
  addTearDown(fixture.dispose);
  tester.view.physicalSize = const Size(430, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    VaultApplication(controller: fixture.controller, initialPage: page),
  );
  await tester.pumpAndSettle();
  return fixture;
}

void main() {
  testWidgets(
    'password setup requires matching password and recovery acknowledgment',
    (tester) async {
      final fixture = await mountVault(tester, setup: true);
      expect(find.text('设置主密码'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.enterText(find.byType(TextFormField).first, testPassword);
      await tester.enterText(
        find.byType(TextFormField).last,
        'FICTIONAL-MISMATCH',
      );
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('创建加密资料库'));
      await tester.pumpAndSettle();
      expect(find.text('两次输入不一致'), findsOneWidget);
      expect(fixture.controller.status, VaultStatus.setup);
      await tester.enterText(find.byType(TextFormField).last, testPassword);
      await tester.runAsync(() async {
        await tester.tap(find.text('创建加密资料库'));
        while (fixture.controller.busy) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();
      expect(fixture.controller.status, VaultStatus.unlocked);
      expect(find.text('从第一份资料开始'), findsOneWidget);
      expect(find.text('Figma · 设计空间'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'inactivity removes sensitive fields and active dialogs from the navigator',
    (tester) async {
      final fixture = await mountVault(tester, page: 'detail');
      await tester.tap(find.byTooltip('显示密码'));
      await tester.pumpAndSettle();
      expect(find.text('DEMO-ONLY-NOT-A-SECRET'), findsOneWidget);
      await tester.ensureVisible(find.text('删除资料'));
      await tester.tap(find.text('删除资料'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      fixture.controller.setLockMinutes(1);
      fixture.controller.touch();
      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('DEMO-ONLY-NOT-A-SECRET'), findsNothing);
      expect(find.text('主密码解锁'), findsOneWidget);
      expect(fixture.controller.repository, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'background locks immediately and resuming never silently unlocks',
    (tester) async {
      final fixture = await mountVault(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(fixture.controller.status, VaultStatus.locked);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('主密码解锁'), findsOneWidget);
      expect(find.text('Figma · 设计空间'), findsNothing);
    },
  );

  testWidgets('manual lock discards unsaved editor inputs', (tester) async {
    final fixture = await mountVault(tester, page: 'new');
    await tester.enterText(
      find.byType(TextFormField).first,
      'FICTIONAL-UNSAVED',
    );
    fixture.controller.lock();
    await tester.pumpAndSettle();
    expect(find.text('FICTIONAL-UNSAVED'), findsNothing);
    await tester.runAsync(() => fixture.controller.unlock(testPassword));
    await tester.pumpAndSettle();
    expect(find.text('FICTIONAL-UNSAVED'), findsNothing);
    expect(fixture.controller.repository!.search('FICTIONAL-UNSAVED'), isEmpty);
  });
}
