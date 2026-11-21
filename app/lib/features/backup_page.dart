import '../localization.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
import '../utils/time_format.dart';
import '../platform/platform_bridge.dart';
import '../services/backup_service.dart';
import '../services/sync_service.dart';
import '../services/secure_http.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key, required this.vault, this.incoming});
  final VaultRepository vault;
  final Uint8List? incoming;
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final password = TextEditingController(),
      url = TextEditingController(),
      user = TextEditingController(),
      token = TextEditingController(),
      syncPassword = TextEditingController();
  late final backup = BackupService(widget.vault.crypto);
  late final sync = SyncService(backup);
  bool busy = false, includeCredentials = true, restoreSettings = false;
  String status = '';
  @override
  void initState() {
    super.initState();
    final cfg = widget.vault.settings['syncConfig'] as Map? ?? {};
    url.text = cfg['url'] as String? ?? '';
    user.text = cfg['user'] as String? ?? '';
    token.text = cfg['token'] as String? ?? '';
    syncPassword.text = cfg['passphrase'] as String? ?? '';
  }

  @override
  void dispose() {
    sync.close();
    for (final c in [password, url, user, token, syncPassword]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      status = '';
    });
    try {
      await action();
    } on ServiceFailure catch (e) {
      if (mounted) setState(() => status = e.message);
    } catch (_) {
      if (mounted) setState(() => status = copy.backupOperationFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export() async {
    final snapshot = widget.vault.snapshot(credentials: includeCredentials);
    final encrypted = await backup.encrypt(snapshot, password.text);
    if (!mounted) return;
    await PlatformBridge.exportFile(encrypted);
    if (mounted) setState(() => status = copy.backupChooseExportLocation);
  }

  Future<void> restore() async {
    final source = widget.incoming;
    if (source == null) return;
    final remote = await backup.decrypt(source, password.text);
    if (!mounted) return;
    final generation = widget.vault.generation;
    final plan = mergeSnapshots(
      widget.vault.crypto,
      widget.vault.snapshot(),
      remote,
      restoreSettings: restoreSettings,
    );
    if (!await confirmAction(
      context,
      title: copy.backupImportPreview,
      message: copy.backupImportDisclosure(
        (plan.summary).toString(),
        (restoreSettings ? copy.backupImportSettings : copy.backupKeepLocalSettings)
            .toString(),
      ),
      action: copy.backupConfirmImport,
    )) {
      return;
    }
    if (!mounted) return;
    widget.vault.applySnapshot(plan.snapshot, expectedGeneration: generation);
    setState(() => status = copy.backupImportCompleted((plan.summary).toString()));
  }

  void saveSync() {
    try {
      SecureHttp.endpoint(url.text);
      if (syncPassword.text.runes.length < 12) {
        throw ServiceFailure(copy.backupSyncPasswordTooShort);
      }
      widget.vault.updateSettings({
        'syncConfig': {
          'url': url.text.trim(),
          'user': user.text.trim(),
          'token': token.text,
          'passphrase': syncPassword.text,
        },
      });
      feedback(context, copy.backupSyncConfigSaved);
    } on ServiceFailure catch (e) {
      feedback(context, e.message);
    }
  }

  Future<void> synchronize() async {
    final address = url.text.trim(),
        username = user.text.trim(),
        credential = token.text,
        secret = syncPassword.text;
    if (secret.runes.length < 12) {
      throw ServiceFailure(copy.backupSyncPasswordRequired);
    }
    final generation = widget.vault.generation;
    final local = widget.vault.snapshot(credentials: false);
    final remote = await sync.fetch(address, username, credential, secret);
    if (!mounted) return;
    final plan = remote.snapshot == null
        ? MergePlan(local, 0, 0, 0, 0)
        : mergeSnapshots(widget.vault.crypto, local, remote.snapshot!);
    if (!await confirmAction(
      context,
      title: remote.snapshot == null ? copy.backupCreateRemoteTitle : copy.backupSyncPreview,
      message: copy.backupSyncDisclosure(
        (plan.summary).toString(),
        (SecureHttp.endpoint(address).host).toString(),
      ),
      action: copy.backupConfirmSync,
    )) {
      return;
    }
    final bytes = await backup.encrypt(
      VaultSnapshot(
        items: plan.snapshot.items,
        histories: plan.snapshot.histories,
        deleted: plan.snapshot.deleted,
      ),
      secret,
    );
    if (!mounted) return;
    if (widget.vault.generation != generation) {
      throw ServiceFailure(copy.backupPreviewChanged);
    }
    await sync.push(address, username, credential, bytes, remote.etag);
    if (!mounted) return;
    widget.vault.applySnapshot(plan.snapshot, expectedGeneration: generation);
    widget.vault.updateSettings({
      'lastSync': DateTime.now().toUtc().toIso8601String(),
    });
    setState(() => status = copy.backupSyncCompleted((plan.summary).toString()));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        copy.backupTitle,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 10),
      Text(copy.backupIntroduction),
      SectionTitle(copy.backupOfflineSection),
      TextField(
        controller: password,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: copy.backupPasswordLabel,
          helperText: copy.backupPasswordHelp,
          helperMaxLines: 3,
        ),
      ),
      TextButton.icon(
        onPressed: busy
            ? null
            : () async {
                final code = backup.recoveryCode();
                password.text = code;
                await showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(copy.backupRecoveryCodeTitle),
                    content: SelectableText(
                      copy.backupRecoveryCodeDisclosure((code).toString()),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(copy.backupRecoveryCodeAcknowledged),
                      ),
                    ],
                  ),
                );
              },
        icon: const Icon(Icons.password),
        label: Text(copy.backupGenerateRecoveryCode),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(copy.backupIncludeCredentials),
        subtitle: Text(copy.backupCredentialsHelp),
        value: includeCredentials,
        onChanged: (v) => setState(() => includeCredentials = v!),
      ),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          FilledButton(
            onPressed: busy ? null : () => run(export),
            child: Text(copy.backupExport),
          ),
          OutlinedButton(
            onPressed: busy ? null : () => run(PlatformBridge.importFile),
            child: Text(copy.backupSelectFile),
          ),
        ],
      ),
      if (widget.incoming != null) ...[
        const SizedBox(height: 16),
        Text(copy.backupSelectedBytes((widget.incoming!.length).toString())),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(copy.backupImportCredentials),
          subtitle: Text(copy.backupImportCredentialsHelp),
          value: restoreSettings,
          onChanged: (v) => setState(() => restoreSettings = v!),
        ),
        FilledButton(
          onPressed: busy ? null : () => run(restore),
          child: Text(copy.backupDecryptPreview),
        ),
      ],
      SectionTitle(copy.backupWebdavSection),
      Text(copy.backupWebdavIntroduction),
      const SizedBox(height: 16),
      TextField(
        controller: url,
        decoration: InputDecoration(
          labelText: copy.backupAddressLabel,
          helperText: copy.backupAddressHelp,
          helperMaxLines: 3,
          hintText: copy.backupFileAddressExample,
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: user,
        decoration: InputDecoration(
          labelText: copy.backupUsernameLabel,
          helperText: copy.backupUsernameHelp,
          helperMaxLines: 3,
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: token,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: copy.backupAuthorizationLabel,
          helperText: copy.backupAuthorizationHelp,
          helperMaxLines: 3,
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: syncPassword,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: copy.backupSyncPasswordLabel,
          helperText: copy.backupSyncPasswordHelp,
          helperMaxLines: 3,
        ),
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          OutlinedButton(
            onPressed: busy ? null : saveSync,
            child: Text(copy.backupSaveSyncConfig),
          ),
          FilledButton(
            onPressed: busy ? null : () => run(synchronize),
            child: Text(copy.backupPreviewSync),
          ),
        ],
      ),
      if (widget.vault.settings['lastSync'] != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            copy.backupLastSync(
              (formatStoredTime(widget.vault.settings['lastSync'] as String))
                  .toString(),
            ),
          ),
        ),
      if (busy)
        const Padding(
          padding: EdgeInsets.all(18),
          child: LinearProgressIndicator(),
        ),
      if (status.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(status),
        ),
      const PrivacyNotice(),
    ],
  );
}
