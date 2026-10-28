import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../domain/vault_item.dart';
import '../design/components.dart';
import '../design/theme.dart';

class AssistantPage extends StatelessWidget {
  const AssistantPage({super.key, required this.open, required this.create});
  final ValueChanged<String> open;
  final VoidCallback create;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('AI 智能助手', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 10),
      Text('整理思绪，也尊重你的每一次决定。', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 36),
      const Center(
        child: Icon(
          Icons.auto_awesome_outlined,
          size: 52,
          color: Palette.accent,
        ),
      ),
      const SizedBox(height: 24),
      Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('准备好，再开始', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            const Text('文字与图片模型尚未接入。本阶段不会分析或上传输入内容，也不会生成、猜测任何密码或精确资料。'),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => open('models'),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('配置模型与提示词'),
            ),
          ],
        ),
      ),
      const SectionTitle('你可以先体验'),
      ListTile(
        leading: const Icon(Icons.edit_note_rounded, color: Palette.accent),
        title: const Text('手动记录一份资料'),
        subtitle: const Text('结构化字段 → 预览 → 确认保存'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: create,
      ),
      ListTile(
        leading: const Icon(
          Icons.document_scanner_outlined,
          color: Palette.mint,
        ),
        title: const Text('了解图片识别流程'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => open('image'),
      ),
      ListTile(
        leading: const Icon(Icons.fact_check_outlined, color: Palette.accent),
        title: const Text('查看待确认建议'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => open('tasks'),
      ),
      const PrivacyNotice(),
    ],
  );
}

class ImagePage extends StatelessWidget {
  const ImagePage({super.key, required this.create, required this.configure});
  final VoidCallback create, configure;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('图片识别', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 24),
      const StatePanel(
        icon: Icons.document_scanner_outlined,
        title: '图片模型尚未接入',
        message: '当前版本不读取相册、不接收原图、不上传图片。',
      ),
      Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('后续的安全流程', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 14),
            const Text(
              '1. 选择图片并确认外部处理边界\n2. 模型提取结构化字段\n3. 逐项检查、修改并确认\n4. 加密保存结果，清理临时原图',
            ),
            const SizedBox(height: 16),
            Text(
              '本地删除不代表服务商已删除。只发送本次任务必需的图片，不长期保存原图。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      FilledButton(onPressed: configure, child: const Text('查看图片模型配置')),
      const SizedBox(height: 10),
      OutlinedButton(onPressed: create, child: const Text('先手动记录资料')),
      const PrivacyNotice(),
    ],
  );
}

class SecurityPage extends StatelessWidget {
  const SecurityPage({super.key, required this.open});
  final ValueChanged<String> open;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              '验证码与安全中心',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton(
            tooltip: '邮箱授权管理',
            onPressed: () => open('mail'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text('集中查看，不再来回切换。', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 24),
      const StatePanel(
        icon: Icons.mark_email_unread_outlined,
        title: '尚未连接邮箱',
        message: '当前没有验证码或安全邮件。邮箱连接将在后续阶段接入。',
      ),
      const SizedBox(height: 22),
      OutlinedButton.icon(
        onPressed: () => open('mail'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('管理 Gmail / QQ 邮箱'),
      ),
      const PrivacyNotice(),
    ],
  );
}

class MailPage extends StatelessWidget {
  const MailPage({super.key});
  void explain(BuildContext context, String name) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('$name 尚未接入'),
      content: Text(
        name == 'Gmail'
            ? '后续通过官方 Gmail API 与 OAuth 授权，使用最小读取权限。当前不会打开授权页或存储令牌。'
            : '后续通过 IMAP over TLS 与专用授权码连接。当前不接收真实授权码，不使用 QQ 登录密码。',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('知道了'),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('邮箱授权管理', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      Text(
        '只关注验证码与安全信息。无需完整邮箱客户端。',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SectionTitle('添加邮箱'),
      for (final name in ['Gmail', 'QQ 邮箱'])
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.alternate_email_rounded,
                      color: Palette.accent,
                    ),
                    const SizedBox(width: 12),
                    Text(name, style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    const Pill('未连接', color: Palette.muted),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  name == 'Gmail' ? '官方 API · OAuth 授权' : 'IMAP · 专用授权码',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => explain(context, name),
                  child: const Text('了解授权方式 · 未接入'),
                ),
              ],
            ),
          ),
        ),
      const SectionTitle('授权生命周期'),
      const Text(
        '后续将展示已授权、授权过期、连接错误、重连和解除授权。当前版本没有有效授权，因此不提供虚构的“重连成功”或“已撤销”状态。',
      ),
      const PrivacyNotice(),
    ],
  );
}

class TasksPage extends StatelessWidget {
  const TasksPage({super.key, required this.create});
  final VoidCallback create;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('待处理事项', style: Theme.of(context).textTheme.headlineMedium),
      const StatePanel(
        icon: Icons.task_alt_rounded,
        title: '暂时没有待处理事项',
        message: '尚未连接邮箱或 AI 服务，不会生成或写入资料建议。',
      ),
      OutlinedButton(onPressed: create, child: const Text('手动记录资料')),
      const PrivacyNotice(),
    ],
  );
}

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
