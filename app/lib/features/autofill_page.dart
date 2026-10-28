import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../domain/vault_item.dart';
import '../design/components.dart';
import '../platform/platform_bridge.dart';

class AutofillPage extends StatefulWidget {
  const AutofillPage({super.key, required this.vault, required this.target});
  final VaultRepository vault;
  final Map<String, dynamic> target;
  @override
  State<AutofillPage> createState() => _AutofillPageState();
}

class _AutofillPageState extends State<AutofillPage> {
  bool showAll = false;
  String get domain => widget.target['domain'] as String? ?? '';
  String get package => widget.target['package'] as String? ?? '';
  bool matches(VaultItem item) {
    if (domain.isNotEmpty) {
      final website = item.fields['网站'] ?? '';
      final uri = Uri.tryParse(
        website.contains('://') ? website : 'https://$website',
      );
      return uri?.host.toLowerCase() == domain.toLowerCase();
    }
    return (item.fields['应用包名'] ?? '') == package;
  }

  Future<void> select(VaultItem item) async {
    final password = item.fields['密码'];
    if (password == null || password.isEmpty) {
      feedback(context, '此条目没有密码字段。');
      return;
    }
    if (!await confirmAction(
      context,
      title: '填写到这个目标？',
      message:
          '应用：$package\n网站：${domain.isEmpty ? '未提供' : domain}\n账号：${item.title}\n${matches(item) ? '匹配已保存的目标。' : '此账号未匹配目标，请仔细核对后再填写。'}',
      action: '确认填写',
    )) {
      return;
    }
    if (!mounted) return;
    try {
      await PlatformBridge.fill(item.fields['账号'] ?? '', password);
    } catch (_) {
      if (mounted) feedback(context, '自动填写请求已过期，请返回目标应用重新触发。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.vault.items.where((v) => v.kind == ItemKind.account);
    final values = all.where((v) => showAll || matches(v)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('选择要填写的账号', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        Surface(
          child: Text('目标应用：$package\n目标网站：${domain.isEmpty ? '未提供' : domain}'),
        ),
        const SizedBox(height: 16),
        if (values.isEmpty)
          const Text('没有匹配的账号。网站按域名匹配；App 可在账号中添加“应用包名”自定义字段。'),
        for (final item in values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.key),
            title: Text(item.title),
            subtitle: Text(item.fields['账号'] ?? ''),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => select(item),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('显示全部账号，手动核对目标'),
          value: showAll,
          onChanged: (v) => setState(() => showAll = v),
        ),
        const PrivacyNotice(),
      ],
    );
  }
}
