import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/domain/autofill.dart';
import 'package:yixia/features/autofill_confirmation.dart';
import 'package:yixia/localization.dart';
import 'package:yixia/platform/credential_bridge.dart';
import 'package:yixia/platform/platform_bridge.dart';

import 'auth_widget_test.dart' show mountVault;
import 'support/test_vault.dart';

void main() {
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(CredentialBridge.channel, (_) async => null);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(CredentialBridge.channel, null);
  });
  const link = AutofillAssociation(
    packageAppId: 'test.fictional',
    domain: '',
    role: 'password',
    itemId: '00000000000000000000000000000001',
    fieldKey: '密码',
  );
  test(
    'confirmation state consumes once and requires an explicit positive answer',
    () {
      final ignored = AutofillLoginAttempt([link]);
      expect(ignored.answer(confirmed: true), isEmpty);
      expect(ignored.beginQuestion(), isTrue);
      expect(ignored.beginQuestion(), isFalse);
      final failed = AutofillLoginAttempt([link])..beginQuestion();
      expect(failed.answer(confirmed: false), isEmpty);
      expect(failed.answer(confirmed: true), isEmpty);
      final success = AutofillLoginAttempt([link])..beginQuestion();
      expect(success.answer(confirmed: true), [link]);
      expect(success.answer(confirmed: true), isEmpty);
    },
  );

  for (final answer in ['success', 'failed', 'ignored', 'locked']) {
    testWidgets('return receipt is asked once, learning condition: $answer', (
      tester,
    ) async {
      Map<String, dynamic>? receipt;
      var acknowledgments = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(PlatformBridge.channel, (call) async {
            if (call.method == 'consumePending') return receipt;
            if (call.method == 'acknowledgePending') {
              receipt = null;
              acknowledgments++;
              return false;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(PlatformBridge.channel, null),
      );
      final fixture = await mountVault(tester);
      final repo = fixture.controller.repository!;
      final item = repo.items.firstWhere((i) => i.fields.containsKey('密码'));
      final references = [
        AutofillAssociation(
          packageAppId: 'test.fictional',
          domain: '',
          role: 'password',
          itemId: item.id,
          fieldKey: '密码',
        ),
      ];
      receipt = {
        'type': 'autofillConfirmation',
        'handoffId': 'fictional-receipt',
        'links': references.map((link) => link.toJson()).toList(),
      };
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text(copy.autofillLoginQuestion), findsOneWidget);
      expect(acknowledgments, 1);
      expect(repo.autofillAssociations, isEmpty);
      if (answer == 'locked') {
        fixture.controller.lock();
        await tester.pumpAndSettle();
        await tester.runAsync(() => fixture.controller.unlock(testPassword));
        await tester.pumpAndSettle();
        expect(fixture.controller.repository!.autofillAssociations, isEmpty);
      } else {
        if (answer == 'success') {
          await tester.tap(find.text(copy.autofillLoginSucceeded));
        } else if (answer == 'failed') {
          await tester.tap(find.text(copy.autofillLoginFailed));
        } else {
          await tester.binding.handlePopRoute();
        }
        await tester.pumpAndSettle();
        expect(repo.autofillAssociations.length, answer == 'success' ? 1 : 0);
        if (answer == 'success') {
          repo.recordAutofillOutcome(
            references,
            succeeded: true,
            pageError: false,
          );
          expect(repo.autofillAssociations.length, 1);
          expect(
            repo.settings['autofillAssociations'].toString(),
            isNot(contains(item.fields['密码']!)),
          );
          fixture.controller.lock();
          await tester.pumpAndSettle();
          await tester.runAsync(() => fixture.controller.unlock(testPassword));
          await tester.pumpAndSettle();
          expect(fixture.controller.repository!.autofillAssociations.length, 1);
        }
      }
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text(copy.autofillLoginQuestion), findsNothing);
      expect(acknowledgments, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('same confirmation object cannot ask or write twice', (
    tester,
  ) async {
    final fixture = (await tester.runAsync(() => makeTestVault()))!;
    addTearDown(fixture.dispose);
    final attempt = AutofillLoginAttempt([link]);
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) {
            context = ctx;
            return const Scaffold();
          },
        ),
      ),
    );
    final first = confirmReturnedAutofill(
      context,
      fixture.controller.repository!,
      attempt,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(copy.autofillLoginFailed));
    await tester.pumpAndSettle();
    await first;
    await confirmReturnedAutofill(
      context,
      fixture.controller.repository!,
      attempt,
    );
    expect(find.byType(AlertDialog), findsNothing);
  });
}
