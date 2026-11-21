import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/design/theme.dart';
import 'package:yixia/features/unlock.dart';
import 'package:yixia/localization.dart';
import 'package:yixia/vault_application.dart';

import 'support/fonts.dart';
import 'support/test_vault.dart';

void main() {
  setUpAll(loadAppFonts);
  for (final light in [false, true]) {
    for (final page in [
      'home',
      'library',
      'detail',
      'new',
      'editor',
      'settings',
      'unlock',
    ]) {
      testWidgets('$page layout in ${light ? 'light' : 'dark'} theme', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final fixture = (await tester.runAsync(
          () => makeTestVault(locked: page == 'unlock'),
        ))!;
        addTearDown(fixture.dispose);
        fixture.controller.repository?.updateSettings({'light': light});
        await tester.pumpWidget(
          RepaintBoundary(
            key: const Key('stage7'),
            child: page == 'unlock'
                ? MaterialApp(
                    locale: AppLocalization.locale,
                    localizationsDelegates:
                        AppLocalization.localizationsDelegates,
                    supportedLocales: AppLocalization.supportedLocales,
                    theme: buildTheme(
                      light ? Brightness.light : Brightness.dark,
                    ),
                    home: UnlockPage(controller: fixture.controller),
                  )
                : VaultApplication(
                    controller: fixture.controller,
                    initialPage: page == 'editor' ? 'new' : page,
                  ),
          ),
        );
        await tester.pumpAndSettle();
        if (page == 'editor') {
          await tester.tap(find.text('网站/应用账号'));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        final scaffold = tester.element(find.byType(Scaffold).first);
        expect(
          Theme.of(scaffold).brightness,
          light ? Brightness.light : Brightness.dark,
        );
        // Review artifacts only; no golden baselines are written or compared.
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('stage7')),
        );
        await tester.runAsync(() async {
          final raster = await boundary.toImage();
          final png = await raster.toByteData(format: ui.ImageByteFormat.png);
          raster.dispose();
          await File('/tmp/yixia-stage7-$page-${light ? 'light' : 'dark'}.png')
              .writeAsBytes(png!.buffer.asUint8List());
        });
      });
    }
  }
}
