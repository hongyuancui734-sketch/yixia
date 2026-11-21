import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/features/autofill_page.dart';
import 'package:yixia/features/library.dart';
import 'package:yixia/features/ai_page.dart';
import 'package:yixia/localization.dart';
import 'package:yixia/design/theme.dart';
import 'package:yixia/design/components.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/services/ai_service.dart';
import 'package:yixia/services/ai_workspace.dart';

import 'stage8_ai_test.dart' show WorkspaceService;

import 'auth_widget_test.dart' show mountVault;
import 'support/test_vault.dart';

void main() {
  testWidgets(
    'AI rollover clears stale history before typing and keeps new input',
    (tester) async {
      final fixture = (await tester.runAsync(() => makeTestVault()))!;
      addTearDown(fixture.dispose);
      final vault = fixture.controller.repository!;
      var now = DateTime(2026, 11, 21, 23, 59);
      var remembered = '';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AiPage(
                vault: vault,
                now: () => now,
                initialText: '昨天的虚构输入',
                rememberText: (text) => remembered = text,
                review: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      vault.updateSettings({
        'aiHistory': ['昨天的虚构历史'],
      });
      now = DateTime(2026, 11, 22);
      await tester.ensureVisible(find.byType(TextField));
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(vault.settings['aiHistory'], isEmpty);
      await tester.enterText(find.byType(TextField), '今天的新资料');
      await tester.pump();
      expect(remembered, '今天的新资料');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '今天的新资料',
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'AI maintenance opens a review draft and never saves proposals itself',
    (tester) async {
      final fixture = (await tester.runAsync(() => makeTestVault()))!;
      addTearDown(fixture.dispose);
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final vault = fixture.controller.repository!;
      final source = vault.items.first;
      vault.updateSettings({
        'textConfig': const AiConfig(apiKey: 'FICTIONAL').toJson(),
      });
      final service = WorkspaceService()
        ..response =
            '{"matches":[],"suggestions":[{"id":"${source.id}","title":"虚构整理名称","reason":"请 Boss 核对分类与缺失字段"}]}';
      VaultItem? reviewed;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark),
          home: Scaffold(
            body: SingleChildScrollView(
              child: AiPage(
                vault: vault,
                initialTask: AiTask.maintain,
                service: service,
                rememberText: (_) {},
                review: (item) => reviewed = item,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(copy.aiRunTask));
      await tester.tap(find.text(copy.aiRunTask));
      await tester.pumpAndSettle();
      await tester.tap(find.text(copy.aiSendAction));
      await tester.pumpAndSettle();
      expect(find.text('虚构整理名称'), findsOneWidget);
      expect(vault.byId(source.id).title, source.title);
      await tester.ensureVisible(find.text(copy.aiReviewProposal));
      await tester.tap(find.text(copy.aiReviewProposal));
      expect(reviewed!.id, source.id);
      expect(reviewed!.fields, source.displayFields);
      expect(reviewed!.title, '虚构整理名称');
      expect(vault.byId(source.id).title, source.title);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'library retains query filter sort and scroll through detail and back',
    (tester) async {
      await mountVault(tester, page: 'library');
      await tester.tap(find.text(copy.librarySortRecent));
      await tester.pumpAndSettle();
      await tester.tap(find.text(copy.librarySortTitle));
      await tester.pumpAndSettle();
      final titles = tester
          .widgetList<ItemTile>(find.byType(ItemTile))
          .map((tile) => tile.item.title)
          .toList();
      expect(titles, List<String>.of(titles)..sort());
      await tester.tap(find.text(copy.libraryFavorites));
      await tester.enterText(find.byType(TextField).first, 'Figma');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Figma · 设计空间'));
      final before = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;
      await tester.tap(find.text('Figma · 设计空间'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Figma',
      );
      expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels,
        closeTo(before, 1),
      );
      expect(find.byType(LibraryPage), findsOneWidget);
      final view = tester
          .widget<LibraryPage>(find.byType(LibraryPage))
          .viewState!;
      expect(view.favorites, isTrue);
      expect(view.sort, LibrarySort.title);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'editor global navigation asks before discarding and AI round trip retains values',
    (tester) async {
      await mountVault(tester, page: 'new');
      await tester.enterText(
        find.byType(TextFormField).first,
        'FICTIONAL-UNSAVED-STAGE8',
      );
      await tester.tap(find.byType(NavigationDestination).last);
      await tester.pumpAndSettle();
      expect(find.text(copy.editorLeaveTitle), findsOneWidget);
      await tester.tap(find.text(copy.commonCancel));
      await tester.pumpAndSettle();
      expect(find.text('FICTIONAL-UNSAVED-STAGE8'), findsOneWidget);
      await tester.ensureVisible(find.text(copy.aiEditorAssist));
      await tester.tap(find.text(copy.aiEditorAssist));
      await tester.pumpAndSettle();
      expect(find.byType(AiPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('FICTIONAL-UNSAVED-STAGE8'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(copy.editorLeaveTitle), findsOneWidget);
    },
  );

  testWidgets('picker search filters candidates without matching passwords', (
    tester,
  ) async {
    final fixture = (await tester.runAsync(() => makeTestVault()))!;
    addTearDown(fixture.dispose);
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AutofillPage(
              vault: fixture.controller.repository!,
              target: const {'domain': 'figma.example.invalid'},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Figma');
    await tester.pumpAndSettle();
    expect(find.text('Figma · 设计空间'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'DEMO-ONLY-NOT-A-SECRET');
    await tester.pumpAndSettle();
    expect(find.text('Figma · 设计空间'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
