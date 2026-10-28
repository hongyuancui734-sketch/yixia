import 'package:flutter/material.dart';

import 'application/vault_controller.dart';
import 'design/theme.dart';
import 'security/failure.dart';
import 'vault_application.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (_) => SafeLog.record(SecurityEvent.frameworkError);
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    SafeLog.record(SecurityEvent.frameworkError);
    return true;
  };
  ErrorWidget.builder = (_) => const Center(child: Text('界面暂时不可用，请锁定后重试。'));
  try {
    final controller = await VaultController.android();
    await controller.initialize();
    runApp(VaultApplication(controller: controller));
  } catch (_) {
    SafeLog.record(SecurityEvent.operationFailed, FailureCode.deviceKey);
    runApp(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: const Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('设备安全组件暂不可用。请重新启动应用，勿卸载或清除数据。'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
