import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
import '../design/theme.dart';
import '../domain/vault_item.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.vault,
    required this.open,
    required this.detail,
    required this.create,
    required this.search,
  });
  final VaultRepository vault;
  final ValueChanged<String> open, search;
  final ValueChanged<VaultItem> detail;
  final VoidCallback create;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void submit() {
    final q = input.text.trim();
    if (q.isEmpty) {
      feedback(context, '输入资料名称，或点击下方快捷入口');
      return;
    }
    if (q.startsWith('记住') || q.contains('整理')) {
      widget.open('assistant');
    } else {
      widget.search(q);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1150;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Pill('YOUR PRIVATE SPACE', icon: Icons.blur_on_rounded),
              ),
            ),
            IconButton(
              tooltip: '安全与同步设置',
              onPressed: () => widget.open('settings'),
              icon: const Icon(Icons.shield_outlined, size: 22),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          '把重要的事，\n安心放在这里。',
          style: Theme.of(context).textTheme.headlineLarge
              ?.copyWith(fontSize: wide ? 38 : 30, height: 1.5),
        ),
        const SizedBox(height: 10),
        Text(
          '少一点记忆负担，多一点从容。',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: Theme.of(context).brightness == Brightness.dark
                  ? [const Color(0xFF242D4E), const Color(0xFF18263A)]
                  : [const Color(0xFFE9E5FF), const Color(0xFFE0F0F6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Palette.accent.withValues(alpha: .3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        color: Palette.accent,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '让忆匣帮你记得',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Pill('本地搜索'),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: input,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  hintText: '查找资料，或记住一件事…',
                  hintStyle: const TextStyle(fontSize: 14),
                  suffixIcon: IconButton(
                    tooltip: '提交智能输入',
                    onPressed: submit,
                    icon: const Icon(
                      Icons.arrow_upward_rounded,
                      color: Palette.accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 13),
              Text(
                '试试「Figma」或「Wi-Fi」  ·  AI 识别尚未接入',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            // Keep labels readable at the user's chosen text size, allowing
            // fewer columns instead of shrinking or clipping enlarged text.
            final textScale = MediaQuery.textScalerOf(context).scale(13) / 13;
            final columns =
                ((constraints.maxWidth + 10) / (80 * textScale + 10))
                    .floor()
                    .clamp(1, 3);
            final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _Quick(
                  icon: Icons.add_rounded,
                  label: '快速记录',
                  hint: '留住重要信息',
                  color: Palette.accent,
                  width: width,
                  tap: widget.create,
                ),
                _Quick(
                  icon: Icons.document_scanner_outlined,
                  label: '图片识别',
                  hint: '提取图片信息',
                  color: const Color(0xFF78BAD5),
                  width: width,
                  tap: () => widget.open('image'),
                ),
                _Quick(
                  icon: Icons.pin_outlined,
                  label: '验证码',
                  hint: '集中查看',
                  color: Palette.mint,
                  width: width,
                  tap: () => widget.open('security'),
                ),
              ],
            );
          },
        ),
        SectionTitle(
          '待你确认',
          action: '查看全部  →',
          onTap: () => widget.open('tasks'),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => widget.open('tasks'),
            child: Surface(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: Palette.accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_outlined,
                      size: 22,
                      color: Palette.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '查看待处理事项',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '尚未连接邮箱或 AI 服务',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Palette.muted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
        SectionTitle(
          '最近使用',
          action: '打开资料库  →',
          onTap: () => widget.open('library'),
        ),
        ...widget.vault.items
            .take(3)
            .map((e) => ItemTile(e, onTap: () => widget.detail(e))),
        if (widget.vault.items.isEmpty)
          StatePanel(
            icon: Icons.inventory_2_outlined,
            title: '从第一份资料开始',
            message: '这里没有预置数据。手动记录后即可离线查找。',
            action: '记录第一份资料',
            onAction: widget.create,
          ),
        const PrivacyNotice(),
      ],
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick({
    required this.icon,
    required this.label,
    required this.hint,
    required this.color,
    required this.width,
    required this.tap,
  });
  final IconData icon;
  final String label, hint;
  final Color color;
  final double width;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
          child: Column(
            children: [
              Icon(icon, size: 25, color: color),
              const SizedBox(height: 11),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
