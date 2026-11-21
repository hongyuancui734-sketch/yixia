import 'package:flutter/material.dart';

import 'application/vault_controller.dart';
import 'design/theme.dart';
import 'localization.dart';
import 'platform/credential_bridge.dart';
import 'security/failure.dart';
import 'vault_application.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (_) => SafeLog.record(SecurityEvent.frameworkError);
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    SafeLog.record(SecurityEvent.frameworkError);
    return true;
  };
  ErrorWidget.builder = (_) =>
      Center(child: Text(copy.startupFrameworkFailure));
  try {
    await CredentialBridge.acquire();
    final controller = await VaultController.android();
    await controller.initialize();
    runApp(VaultApplication(controller: controller));
  } catch (_) {
    SafeLog.record(SecurityEvent.operationFailed, FailureCode.deviceKey);
    runApp(
      MaterialApp(
        locale: AppLocalization.locale,
        localizationsDelegates: AppLocalization.localizationsDelegates,
        supportedLocales: AppLocalization.supportedLocales,
        theme: buildTheme(Brightness.dark),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(copy.startupSecurityFailure),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
