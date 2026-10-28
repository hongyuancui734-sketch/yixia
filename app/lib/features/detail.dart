import 'package:flutter/material.dart';

import '../security/secure_clipboard.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
import '../design/theme.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({
    super.key,
    required this.vault,
    required this.id,
    required this.edit,
    required this.back,
    required this.history,
  });
  final VaultRepository vault;
  final String id;
  final VoidCallback edit, back, history;
  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final Set<String> visible = {};
  @override
  Widget build(BuildContext context) {
    final item = widget.vault.byId(widget.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: widget.back,
              tooltip: '返回资料库',
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            Text('资料详情', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            const Pill('已加密'),
          ],
        ),
        const SizedBox(height: 26),
        Center(
          child: Column(
            children: [
              ItemAvatar(item, size: 76),
              const SizedBox(height: 18),
              Text(
                item.title,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  Pill(item.kind.label, color: item.kind.color),
                  ...item.tags.map((e) => Pill('# $e', color: Palette.muted)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: widget.edit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('编辑资料'),
              ),
            ),
            const SizedBox(width: 12),
            IconButton.outlined(
              tooltip: item.favorite ? '取消星标' : '添加星标',
              onPressed: () =>
                  runVaultAction(context, () => widget.vault.favorite(item.id)),
              icon: Icon(
                item.favorite ? Icons.star_rounded : Icons.star_border_rounded,
                color: Palette.accent,
              ),
            ),
          ],
        ),
        const SectionTitle('资料信息'),
        Surface(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Column(
            children: [
              for (final entry in item.fields.entries) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.key,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 7),
                            SelectableText(
                              item.isSensitive(entry.key) &&
                                      !visible.contains(entry.key)
                                  ? '••••  ••••  ••••'
                                  : entry.value,
                              style: TextStyle(
                                fontSize: 14,
                                letterSpacing:
                                    item.isSensitive(entry.key) &&
                                        !visible.contains(entry.key)
                                    ? 2
                                    : .2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.isSensitive(entry.key))
                        IconButton(
                          tooltip: visible.contains(entry.key)
                              ? '隐藏${entry.key}'
                              : '显示${entry.key}',
                          onPressed: () => setState(() {
                            visible.contains(entry.key)
                                ? visible.remove(entry.key)
                                : visible.add(entry.key);
                          }),
                          icon: Icon(
                            visible.contains(entry.key)
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 19,
                            color: Palette.muted,
                          ),
                        ),
                      IconButton(
                        tooltip: '复制${entry.key}',
                        onPressed: () async {
                          await SecureClipboard.copy(entry.value);
                          if (context.mounted) {
                            feedback(context, '已复制${entry.key}，30 秒后尝试清除');
                          }
                        },
                        icon: const Icon(
                          Icons.copy_outlined,
                          size: 18,
                          color: Palette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (entry.key != item.fields.keys.last)
                  const Divider(height: 1),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Surface(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(
                Icons.history_rounded,
                color: Palette.accent,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '每一次修改，都有迹可循',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '当前版本 v${item.revision} · 加密历史',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '查看修改历史',
                onPressed: widget.history,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '创建时间  ${item.createdLabel}\n最近修改  ${item.modifiedLabel}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('系统自动填写尚未接入'),
              content: const Text(
                '后续将通过 Android AutofillService 实现。阶段一不具备系统凭据访问权限，也不会模拟填写成功。',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('知道了'),
                ),
              ],
            ),
          ),
          icon: const Icon(Icons.password_rounded),
          label: const Text('了解系统自动填写'),
        ),
        const SizedBox(height: 18),
        TextButton.icon(
          onPressed: () async {
            final yes = await confirmAction(
              context,
              title: '删除这份资料？',
              message: '当前资料及其加密历史将一起永久删除，无法恢复。',
              action: '确认删除',
              destructive: true,
            );
            if (yes && context.mounted) {
              if (runVaultAction(context, () => widget.vault.delete(item.id))) {
                widget.back();
                feedback(context, '资料及历史已删除');
              }
            }
          },
          icon: const Icon(Icons.delete_outline, size: 18),
          label: const Text('删除资料'),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFD58C9E)),
        ),
        const PrivacyNotice(),
      ],
    );
  }
}
