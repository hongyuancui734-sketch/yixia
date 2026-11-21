import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/domain/vault_item.dart';
import 'package:yixia/features/autofill_page.dart';
import 'package:yixia/localization.dart';
import 'package:yixia/platform/platform_bridge.dart';

import 'support/test_vault.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final outcome in ['delivered', 'success', 'error', 'cancel']) {
    testWidgets(
      'picker never learns from platform delivery or success alone: $outcome',
      (tester) async {
        final test = (await tester.runAsync(
          () => makeTestVault(seeded: false),
        ))!;
        addTearDown(test.dispose);
        final repo = test.controller.repository!;
        repo.save(
          VaultItem(
            id: '00000000000000000000000000000001',
            title: '虚构银行卡',
            kind: ItemKind.finance,
            fields: {
              '卡号': '0000000000000000',
              '安全码': '000',
              '取款密码': 'FICTIONAL-PIN',
            },
          ),
        );
        Map<dynamic, dynamic>? sent;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(PlatformBridge.channel, (call) async {
              if (call.method != 'fill') return null;
              sent = call.arguments as Map;
              if (outcome == 'error') {
                throw PlatformException(code: 'FICTIONAL');
              }
              return {'status': outcome, 'pageError': false};
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(PlatformBridge.channel, null),
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: AppLocalization.locale,
            localizationsDelegates: AppLocalization.localizationsDelegates,
            supportedLocales: AppLocalization.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: AutofillPage(
                  vault: repo,
                  target: const {
                    'package': 'test.fictional',
                    'domain': '',
                    'roles': ['cc-number', 'cc-csc'],
                  },
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byType(SwitchListTile));
        await tester.pumpAndSettle();
        await tester.tap(find.text('虚构银行卡'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(copy.autofillConfirmFill));
        await tester.pumpAndSettle();
        expect(sent?['fields'], {
          'cc-number': '0000000000000000',
          'cc-csc': '000',
        });
        expect(repo.autofillAssociations, isEmpty);
        expect((sent?['references'] as Map)['fields'], {
          'cc-number': '卡号',
          'cc-csc': '安全码',
        });
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets('picker cancellation never invokes platform fill', (
    tester,
  ) async {
    final test = (await tester.runAsync(() => makeTestVault(seeded: false)))!;
    addTearDown(test.dispose);
    final repo = test.controller.repository!;
    repo.save(
      const VaultItem(
        id: '00000000000000000000000000000001',
        title: '虚构账号',
        kind: ItemKind.account,
        fields: {'密码': 'FICTIONAL', '网站': 'example.test'},
      ),
    );
    var calls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(PlatformBridge.channel, (call) async {
          calls++;
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(PlatformBridge.channel, null),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AutofillPage(
            vault: repo,
            target: const {
              'package': 'test.fictional',
              'domain': 'login.example.test',
              'roles': ['password'],
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('虚构账号'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(copy.commonCancel));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(repo.autofillAssociations, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
