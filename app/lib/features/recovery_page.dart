import '../localization.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../application/vault_controller.dart';
import '../design/components.dart';
import '../platform/platform_bridge.dart';
import '../services/backup_service.dart';
import '../services/secure_http.dart';
import '../security/failure.dart';

class RecoveryPage extends StatefulWidget {
  const RecoveryPage({super.key, required this.controller});
  final VaultController controller;
  @override
  State<RecoveryPage> createState() => _RecoveryPageState();
}

class _RecoveryPageState extends State<RecoveryPage> {
  final passphrase = TextEditingController(),
      password = TextEditingController(),
      repeat = TextEditingController();
  Uint8List? source;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final c in [passphrase, password, repeat]) {
      c.dispose();
    }
    source?.fillRange(0, source!.length, 0);
    super.dispose();
  }

  Future<void> select() async {
    try {
      final bytes = await PlatformBridge.loadBackup();
      if (mounted) setState(() => source = bytes);
    } catch (_) {
      if (mounted) setState(() => error = copy.recoveryReadFailed);
    }
  }

  Future<void> recover() async {
    if (source == null) {
      setState(() => error = copy.recoveryFileRequired);
      return;
    }
    if (password.text != repeat.text || password.text.runes.length < 12) {
      setState(() => error = copy.recoveryPasswordInvalid);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final snapshot = await BackupService(widget.controller.crypto)
          .decrypt(source!, passphrase.text);
      if (!mounted) return;
      if (!await confirmAction(
        context,
        title: copy.recoveryConfirmTitle,
        message: copy.recoveryDisclosure((snapshot.items.length).toString()),
        action: copy.recoveryConfirm,
      )) {
        return;
      }
      if (!mounted) return;
      await widget.controller.recover(snapshot, password.text);
    } on ServiceFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    } on VaultFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = copy.recoveryFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(copy.recoveryTitle)),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(copy.recoveryIntroduction),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: busy ? null : select,
            icon: const Icon(Icons.folder_open),
            label: Text(
              source == null
                  ? copy.recoverySelectFile
                  : copy.recoverySelectedBytes((source!.length).toString()),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: passphrase,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(labelText: copy.recoveryPasswordLabel),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: password,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(labelText: copy.recoveryNewPasswordLabel),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: repeat,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(labelText: copy.recoveryRepeatPasswordLabel),
          ),
          const SizedBox(height: 20),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: busy ? null : recover,
              child: Text(busy ? copy.recoveryRecovering : copy.recoveryDecryptPreview),
            ),
          ),
        ],
      ),
    ),
  );
}
