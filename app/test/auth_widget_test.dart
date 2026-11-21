import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/application/vault_controller.dart';
import 'package:yixia/vault_application.dart';
import 'package:yixia/platform/platform_bridge.dart';
import 'package:yixia/platform/credential_bridge.dart';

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
  if (page == 'new') {
    await tester.tap(find.text('网站/应用账号'));
    await tester.pumpAndSettle();
  }
  return fixture;
}

void main() {
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(CredentialBridge.channel, (_) async => null);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(CredentialBridge.channel, null);
  });
  testWidgets(
    'CM request waits for unlock and opens its confirmation instead of share picker',
    (tester) async {
      var reads = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(CredentialBridge.channel, (call) async {
            if (call.method != 'pending') return null;
            reads++;
            return {
              'mode': 'create',
              'options': [
                {
                  'id': 'FICTIONAL-cm',
                  'type': 'public-key',
                  'rpId': 'fictional.example',
                  'username': 'FICTIONAL-user',
                  'credentialIds': <String>[],
                },
              ],
            };
          });
      final fixture = (await tester.runAsync(() => makeTestVault()))!;
      addTearDown(fixture.dispose);
      fixture.controller.lock();
      await tester.pumpWidget(VaultApplication(controller: fixture.controller));
      await tester.pumpAndSettle();
      expect(reads, 0);
      await tester.runAsync(() => fixture.controller.unlock(testPassword));
      await tester.pumpAndSettle();
      expect(reads, 1);
      expect(find.text('创建通行密钥'), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox());
    },
  );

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
    'background and resume preserve the unlocked session and unsaved draft',
    (tester) async {
      final fixture = await mountVault(tester, page: 'new');
      final repository = fixture.controller.repository;
      await tester.enterText(
        find.byType(TextFormField).first,
        'FICTIONAL-DRAFT',
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(fixture.controller.status, VaultStatus.unlocked);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(fixture.controller.repository, same(repository));
      expect(find.text('FICTIONAL-DRAFT'), findsOneWidget);
      expect(find.text('主密码解锁'), findsNothing);
    },
  );

  testWidgets('idle time still expires in background and resume stays locked', (
    tester,
  ) async {
    final fixture = await mountVault(tester);
    fixture.controller.setLockMinutes(1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 61));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(fixture.controller.repository, isNull);
    expect(find.text('主密码解锁'), findsOneWidget);
  });

  testWidgets(
    'destroying the engine disposes drafts and restart requires unlock',
    (tester) async {
      final fixture = await mountVault(tester, page: 'new');
      await tester.enterText(
        find.byType(TextFormField).first,
        'FICTIONAL-UNSAVED',
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
      await tester.pumpAndSettle();
      expect(fixture.controller.repository, isNull);
      expect(find.text('FICTIONAL-UNSAVED'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() => fixture.restart(unlock: false));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(VaultApplication(controller: fixture.controller));
      await tester.pumpAndSettle();
      expect(find.text('主密码解锁'), findsOneWidget);
    },
  );

  testWidgets('cold pending survives lock and is acknowledged after unlock', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Map<String, Object>? pending = {
      'handoffId': 'cold',
      'type': 'capture',
      'username': 'FICTIONAL-COLD',
      'password': 'DEMO-ONLY',
      'package': 'invalid.fixture',
    };
    var reads = 0;
    messenger.setMockMethodCallHandler(PlatformBridge.channel, (call) async {
      if (call.method == 'consumePending') {
        reads++;
        return pending;
      }
      if (call.method == 'acknowledgePending') {
        if ((call.arguments as Map)['handoffId'] == pending?['handoffId']) {
          pending = null;
        }
        return pending != null;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(PlatformBridge.channel, null),
    );
    final fixture = (await tester.runAsync(() => makeTestVault()))!;
    addTearDown(fixture.dispose);
    fixture.controller.lock();
    await tester.pumpWidget(VaultApplication(controller: fixture.controller));
    await tester.pumpAndSettle();
    expect(reads, 0);
    expect(pending, isNotNull);
    await tester.runAsync(() => fixture.controller.unlock(testPassword));
    await tester.pumpAndSettle();
    expect(find.text('FICTIONAL-COLD'), findsOneWidget);
    expect(pending, isNull);
    expect(fixture.controller.repository!.search('FICTIONAL-COLD'), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('external handoffs arrive in the existing unlocked session', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Map<String, Object>? pending;
    var authorizationCalls = 0;
    messenger.setMockMethodCallHandler(PlatformBridge.channel, (call) async {
      if (call.method == 'consumePending') {
        return pending;
      }
      if (call.method == 'acknowledgePending') {
        if ((call.arguments as Map)['handoffId'] == pending?['handoffId']) {
          pending = null;
        }
        return pending != null;
      }
      if (call.method == 'gmailAuthorize') {
        authorizationCalls++;
        return {'pending': true};
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(PlatformBridge.channel, null),
    );
    final fixture = await mountVault(tester, page: 'assistant');
    final repository = fixture.controller.repository;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    pending = {
      'handoffId': 'hot-one',
      'type': 'text',
      'text': 'FICTIONAL-SHARE-ONE',
    };
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('FICTIONAL-SHARE-ONE'), findsNWidgets(2));
    // A second intent waits until the current editable draft is closed.
    pending = {
      'handoffId': 'hot-two',
      'type': 'text',
      'text': 'FICTIONAL-SHARE-TWO',
    };
    await messenger.handlePlatformMessage(
      PlatformBridge.channel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('pendingAvailable'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('FICTIONAL-SHARE-TWO'), findsNothing);
    expect(find.text('FICTIONAL-SHARE-ONE'), findsNWidgets(2));
    expect(pending?['handoffId'], 'hot-two');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('FICTIONAL-SHARE-TWO'), findsNWidgets(2));
    expect(pending, isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(fixture.controller.repository, same(repository));
    expect(find.text('模型、密钥与提示词设置'), findsNothing);
    pending = {
      'handoffId': 'hot-image',
      'type': 'image',
      'mime': 'image/png',
      'bytes': base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAC0lEQVR4nGNgQAYAAA4AAamRc7EAAAAASUVORK5CYII=',
      ),
    };
    await messenger.handlePlatformMessage(
      PlatformBridge.channel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('pendingAvailable'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('FICTIONAL-SHARE-TWO'), findsNothing);
    expect(fixture.controller.repository, same(repository));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    repository!.updateSettings({
      'mailAccounts': [
        {
          'id': 'fictional-mail',
          'provider': 'Gmail',
          'email': 'fixture@example.invalid',
        },
        {
          'id': 'fictional-mail-two',
          'provider': 'Gmail',
          'email': 'fixture-two@example.invalid',
        },
      ],
    });
    // OAuth can return while the mail page is already mounted. Recreate that
    // page to obtain the newly authorized token, without locking the vault.
    for (var i = 1; i <= 2; i++) {
      pending = {'handoffId': 'gmail-$i', 'type': 'gmail'};
      await messenger.handlePlatformMessage(
        PlatformBridge.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('pendingAvailable'),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
      expect(authorizationCalls, i);
      expect(fixture.controller.repository, same(repository));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'new intent during acknowledgement is drained without losing the notification',
    (tester) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      Map<String, Object>? pending;
      messenger.setMockMethodCallHandler(PlatformBridge.channel, (call) async {
        if (call.method == 'consumePending') return pending;
        if (call.method == 'acknowledgePending') {
          if ((call.arguments as Map)['handoffId'] == 'first') {
            pending = {
              'handoffId': 'second',
              'type': 'capture',
              'username': 'FICTIONAL-RACE-TWO',
            };
            await messenger.handlePlatformMessage(
              PlatformBridge.channel.name,
              const StandardMethodCodec().encodeMethodCall(
                const MethodCall('pendingAvailable'),
              ),
              (_) {},
            );
            // The reply was computed before the next intent arrived.
            return false;
          }
          pending = null;
          return false;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(PlatformBridge.channel, null),
      );
      await mountVault(tester);
      pending = {
        'handoffId': 'first',
        'type': 'capture',
        'username': 'FICTIONAL-RACE-ONE',
      };
      await messenger.handlePlatformMessage(
        PlatformBridge.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('pendingAvailable'),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
      expect(find.text('FICTIONAL-RACE-ONE'), findsOneWidget);
      expect(find.text('FICTIONAL-RACE-TWO'), findsNothing);
      expect(pending?['handoffId'], 'second');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('FICTIONAL-RACE-TWO'), findsOneWidget);
      expect(pending, isNull);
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
