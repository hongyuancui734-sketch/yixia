import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../domain/vault_item.dart';
import '../design/components.dart';
import '../design/theme.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({
    super.key,
    required this.vault,
    required this.id,
    required this.back,
  });
  final VaultRepository vault;
  final String id;
  final VoidCallback back;
  @override
  Widget build(BuildContext context) {
    final current = vault.byId(id), versions = vault.history(id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: back,
              tooltip: '返回详情',
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            Expanded(
              child: Text(
                '修改历史与恢复',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Pill('当前版本', color: Palette.mint),
              const SizedBox(height: 12),
              Text(
                current.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'v${current.revision} · ${current.fields.length} 个字段',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SectionTitle('历史版本'),
        if (versions.isEmpty)
          const StatePanel(
            icon: Icons.history_rounded,
            title: '还没有历史版本',
            message: '编辑并确认保存后，旧版本会加密保存在此设备。',
          ),
        ...versions.map(
          (v) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'v${v.revision} · ${v.title}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '对比：${_difference(current, v)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) =>
                          _VersionComparison(current: current, previous: v),
                    ),
                    icon: const Icon(Icons.compare_arrows_rounded),
                    label: const Text('查看字段对比'),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      if (await confirmAction(
                            context,
                            title: '恢复到 v${v.revision}？',
                            message: '将生成新的当前版本，并保留恢复前的版本。恢复后会作为当前资料用于查找。',
                            action: '确认恢复',
                          ) &&
                          context.mounted) {
                        if (runVaultAction(
                          context,
                          () => vault.restore(id, v),
                        )) {
                          feedback(context, '历史版本已恢复并加密保存');
                        }
                      }
                    },
                    child: const Text('确认恢复此版本'),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (versions.isNotEmpty)
          TextButton(
            onPressed: () async {
              if (await confirmAction(
                    context,
                    title: '永久清除历史？',
                    message: '删除后无法从此资料库恢复历史；当前资料保持不变。',
                    action: '清除历史',
                    destructive: true,
                  ) &&
                  context.mounted) {
                runVaultAction(context, () => vault.clearHistory(id));
              }
            },
            child: const Text('永久删除历史'),
          ),
        const PrivacyNotice(),
      ],
    );
  }

  String _difference(VaultItem a, VaultItem b) {
    final labels = {
      if (a.title != b.title) '名称',
      if (a.kind != b.kind) '类型',
      if (a.tags.join() != b.tags.join()) '标签',
      for (final k in {...a.fields.keys, ...b.fields.keys})
        if (a.fields[k] != b.fields[k]) k,
    };
    return labels.isEmpty ? '内容相同' : '${labels.join('、')} 有变化（敏感原值隐藏）';
  }
}

class _VersionComparison extends StatefulWidget {
  const _VersionComparison({required this.current, required this.previous});
  final VaultItem current, previous;
  @override
  State<_VersionComparison> createState() => _VersionComparisonState();
}

class _VersionComparisonState extends State<_VersionComparison> {
  bool reveal = false;
  @override
  Widget build(BuildContext context) {
    final a = widget.previous, b = widget.current;
    final before = {
      '名称': a.title,
      '类型': a.kind.label,
      '标签': a.tags.join('，'),
      ...a.fields,
    };
    final after = {
      '名称': b.title,
      '类型': b.kind.label,
      '标签': b.tags.join('，'),
      ...b.fields,
    };
    return AlertDialog(
      title: Text('v${a.revision} → v${b.revision}'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('显示敏感字段'),
                value: reveal,
                onChanged: (value) => setState(() => reveal = value),
              ),
              for (final label in {...before.keys, ...after.keys}) ...[
                const Divider(),
                Text(
                  '$label${before[label] != after[label] ? ' · 已变化' : ''}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                SelectableText(
                  '历史：${!reveal && (a.isSensitive(label) || b.isSensitive(label)) ? '••••••' : before[label] ?? '（无此字段）'}',
                ),
                const SizedBox(height: 6),
                SelectableText(
                  '当前：${!reveal && (a.isSensitive(label) || b.isSensitive(label)) ? '••••••' : after[label] ?? '（无此字段）'}',
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭对比'),
        ),
      ],
    );
  }
}
