import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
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
      if (mounted) setState(() => status = '操作未完成，请检查密码长度、网络和解锁状态。');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export() async {
    final snapshot = widget.vault.snapshot(credentials: includeCredentials);
    final encrypted = await backup.encrypt(snapshot, password.text);
    if (!mounted) return;
    await PlatformBridge.exportFile(encrypted);
    if (mounted) setState(() => status = '请在系统文件选择器中选择保存位置。');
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
      title: '导入预览',
      message:
          '${plan.summary}\n冲突保留副本。${restoreSettings ? '同时导入模型与邮箱配置。' : '保留本机配置。'}',
      action: '确认导入',
    )) {
      return;
    }
    if (!mounted) return;
    widget.vault.applySnapshot(plan.snapshot, expectedGeneration: generation);
    setState(() => status = '导入完成。${plan.summary}');
  }

  void saveSync() {
    try {
      SecureHttp.endpoint(url.text);
      if (syncPassword.text.runes.length < 12) {
        throw const ServiceFailure('同步加密口令至少 12 个字符。');
      }
      widget.vault.updateSettings({
        'syncConfig': {
          'url': url.text.trim(),
          'user': user.text.trim(),
          'token': token.text,
          'passphrase': syncPassword.text,
        },
      });
      feedback(context, '同步配置已加密保存');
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
      throw const ServiceFailure('请填写至少 12 字符的同步加密口令。');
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
      title: remote.snapshot == null ? '创建远端加密副本？' : '同步预览',
      message:
          '${plan.summary}\n远端：${SecureHttp.endpoint(address).host}\n服务器仅接收加密文件；AI Key、邮箱授权码和本机设置不随同步迁移。',
      action: '确认同步',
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
      throw const ServiceFailure('预览后资料发生变化，请重新同步。');
    }
    await sync.push(address, username, credential, bytes, remote.etag);
    if (!mounted) return;
    widget.vault.applySnapshot(plan.snapshot, expectedGeneration: generation);
    widget.vault.updateSettings({
      'lastSync': DateTime.now().toUtc().toIso8601String(),
    });
    setState(() => status = '同步成功。${plan.summary}');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('加密备份与同步', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 10),
      const Text('换设备时先创建新保险箱，再导入备份。备份口令独立于主密码，丢失后无法解密。'),
      const SectionTitle('离线备份'),
      TextField(
        controller: password,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(labelText: '备份口令 / 恢复码（至少 12 字符）'),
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
                    title: const Text('离线保管这份恢复码'),
                    content: SelectableText(
                      '$code\n\n此码只解密使用它导出的备份。请抄写或保存到独立安全位置，不要仅放在本保险箱中。',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('已妥善保管'),
                      ),
                    ],
                  ),
                );
              },
        icon: const Icon(Icons.password),
        label: const Text('生成随机恢复码'),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('备份包含模型和邮箱凭据'),
        value: includeCredentials,
        onChanged: (v) => setState(() => includeCredentials = v!),
      ),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          FilledButton(
            onPressed: busy ? null : () => run(export),
            child: const Text('导出加密备份'),
          ),
          OutlinedButton(
            onPressed: busy ? null : () => run(PlatformBridge.importFile),
            child: const Text('选择备份文件'),
          ),
        ],
      ),
      if (widget.incoming != null) ...[
        const SizedBox(height: 16),
        Text('已读取加密备份 · ${widget.incoming!.length} 字节'),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('同时导入备份中的设置和凭据'),
          value: restoreSettings,
          onChanged: (v) => setState(() => restoreSettings = v!),
        ),
        FilledButton(
          onPressed: busy ? null : () => run(restore),
          child: const Text('解密并预览导入'),
        ),
      ],
      const SectionTitle('端到端加密同步 · WebDAV'),
      const Text('先在服务器创建目录，再填写完整文件 URL。所有设备使用相同的 URL 和同步口令。同步是手动触发，离线编辑不受影响。'),
      const SizedBox(height: 16),
      TextField(
        controller: url,
        decoration: const InputDecoration(
          labelText: 'HTTPS 文件 URL',
          hintText: 'https://dav.example.com/vault/yixia.yxb',
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: user,
        decoration: const InputDecoration(labelText: 'WebDAV 用户名'),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: token,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(labelText: 'WebDAV 应用密码 / 授权码'),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: syncPassword,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(labelText: '同步加密口令（与服务器密码不同）'),
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          OutlinedButton(
            onPressed: busy ? null : saveSync,
            child: const Text('保存同步配置'),
          ),
          FilledButton(
            onPressed: busy ? null : () => run(synchronize),
            child: const Text('预览并同步'),
          ),
        ],
      ),
      if (widget.vault.settings['lastSync'] != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text('上次同步：${widget.vault.settings['lastSync']}'),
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
