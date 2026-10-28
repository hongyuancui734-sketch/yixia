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
      if (mounted) setState(() => error = '无法读取备份，请重新选择文件。');
    }
  }

  Future<void> recover() async {
    if (source == null) {
      setState(() => error = '请先选择备份文件。');
      return;
    }
    if (password.text != repeat.text || password.text.runes.length < 12) {
      setState(() => error = '新主密码至少 12 字符，两次输入须一致。');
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
        title: '恢复保险箱？',
        message:
            '备份中有 ${snapshot.items.length} 条资料。将创建新的设备密钥并设置新主密码。当前设备的旧库如存在，会保留为加密归档，不合并也不删除。',
        action: '确认恢复',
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
      if (mounted) setState(() => error = '恢复未完成，原始文件保留。请检查空间后重试。');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('从加密备份恢复')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('用于换机、主密码遗忘或设备密钥丢失。需要以前导出的 .yxb 文件和它对应的备份口令/恢复码。'),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: busy ? null : select,
            icon: const Icon(Icons.folder_open),
            label: Text(
              source == null ? '选择加密备份' : '已选择 ${source!.length} 字节，点击更换',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: passphrase,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: '该备份的口令 / 恢复码'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: password,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: '为恢复后的库设置新主密码'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: repeat,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: '再次输入新主密码'),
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
              child: Text(busy ? '正在校验和恢复…' : '解密并预览恢复'),
            ),
          ),
        ],
      ),
    ),
  );
}
