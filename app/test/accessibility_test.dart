import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/vault_application.dart';

import 'support/test_vault.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final width in [320.0, 360.0]) {
    for (final scale in [1.3, 1.6, 2.0]) {
      testWidgets('home at ${width}px and ${scale}x text remains usable', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final fixture = (await tester.runAsync(() => makeTestVault()))!;
        addTearDown(fixture.dispose);
        await tester.pumpWidget(
          VaultApplication(controller: fixture.controller),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          MediaQuery.textScalerOf(tester.element(find.text('让忆匣帮你记得')))
              .scale(13),
          closeTo(13 * scale, .001),
        );

        // The bottom of the page and the quick entry must remain reachable.
        await tester.ensureVisible(find.text('家里的 Wi-Fi'));
        await tester.pumpAndSettle();
        expect(find.text('家里的 Wi-Fi').hitTestable(), findsOneWidget);
        await tester.ensureVisible(find.text('快速记录'));
        await tester.tap(find.text('快速记录'));
        await tester.pumpAndSettle();
        expect(find.text('选择资料模板'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
