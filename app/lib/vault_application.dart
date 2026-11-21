import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'application/vault_controller.dart';
import 'design/theme.dart';
import 'features/unlock.dart';
import 'localization.dart';
import 'security/device_security.dart';
import 'security/secure_clipboard.dart';

/// The unlocked navigator (including dialogs, drafts and selections) is disposed
/// on lock. No sensitive route remains underneath an authentication overlay.
class VaultApplication extends StatefulWidget {
  const VaultApplication({
    super.key,
    required this.controller,
    this.initialPage,
  });
  final VaultController controller;
  final String? initialPage;
  @override
  State<VaultApplication> createState() => _VaultApplicationState();
}

class _VaultApplicationState extends State<VaultApplication>
    with WidgetsBindingObserver {
  VaultController get controller => widget.controller;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_key);
    controller.addListener(_refresh);
    if (controller.device is AndroidDeviceSecurity) {
      AndroidDeviceSecurity.channel.setMethodCallHandler((call) async {
        if (call.method == 'lock') controller.lock();
      });
    }
  }

  bool _key(KeyEvent event) {
    controller.touch();
    return false;
  }

  void _refresh() {
    if (controller.status != VaultStatus.unlocked) {
      unawaited(SecureClipboard.clear());
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Backgrounding preserves this in-memory session. A destroyed engine/process
    // starts locked; elapsed idle time still applies while Android suspends us.
    if (state == AppLifecycleState.detached) {
      controller.lock();
    } else if (state == AppLifecycleState.resumed) {
      controller.checkDeadline();
    }
  }

  @override
  void dispose() {
    controller.removeListener(_refresh);
    controller.lock();
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_key);
    if (controller.device is AndroidDeviceSecurity) {
      AndroidDeviceSecurity.channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => controller.touch(),
    onPointerMove: (_) => controller.touch(),
    onPointerSignal: (_) => controller.touch(),
    child: controller.status == VaultStatus.unlocked
        ? YixiaApp(
            key: ObjectKey(controller.repository),
            controller: controller,
            initialPage: widget.initialPage,
          )
        : MaterialApp(
            locale: AppLocalization.locale,
            localizationsDelegates: AppLocalization.localizationsDelegates,
            supportedLocales: AppLocalization.supportedLocales,
            key: const ValueKey('locked-navigator'),
            title: copy.appName,
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.dark),
            home: UnlockPage(controller: controller),
          ),
  );
}
