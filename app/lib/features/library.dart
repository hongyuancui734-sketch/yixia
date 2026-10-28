import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
import '../design/theme.dart';
import '../domain/vault_item.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({
    super.key,
    required this.vault,
    required this.detail,
    required this.create,
    this.initialQuery = '',
  });
  final VaultRepository vault;
  final ValueChanged<VaultItem> detail;
  final VoidCallback create;
  final String initialQuery;
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late final TextEditingController query;
  ItemKind? kind;
  bool favorites = false;
  String state = 'ready';
  @override
  void initState() {
    super.initState();
    query = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.vault.search(
      query.text,
      kind: kind,
      favorites: favorites,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '私人资料库',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '妥善收纳，每一份重要。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: '新建资料',
              onPressed: widget.create,
              style: IconButton.styleFrom(
                backgroundColor: Palette.accent.withValues(alpha: .15),
                foregroundColor: Palette.accent,
              ),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Surface(
          child: Row(
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                color: Palette.accent,
                size: 30,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.vault.items.length.toString().padLeft(2, '0')}  份资料',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '仅保存在此设备',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Pill('已加密'),
            ],
          ),
        ),
        const SizedBox(height: 22),
        TextField(
          controller: query,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded, size: 21),
            hintText: '搜索名称、账号或标签',
            hintStyle: const TextStyle(fontSize: 13),
            suffixIcon: query.text.isEmpty
                ? null
                : IconButton(
                    tooltip: '清除搜索',
                    onPressed: () => setState(query.clear),
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 18),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip(
                '全部资料',
                kind == null && !favorites,
                () => setState(() {
                  kind = null;
                  favorites = false;
                }),
              ),
              _chip(
                '星标',
                favorites,
                () => setState(() {
                  favorites = !favorites;
                }),
              ),
              ...ItemKind.values.map(
                (k) => _chip(
                  k.label,
                  kind == k,
                  () => setState(() {
                    kind = kind == k ? null : k;
                  }),
                ),
              ),
            ],
          ),
        ),
        SectionTitle(
          '资料  /  ${result.length.toString().padLeft(2, '0')}',
          action: '最近更新',
          onTap: () => feedback(context, '按最近修改顺序展示'),
        ),
        if (state == 'loading')
          const StatePanel(
            icon: Icons.hourglass_empty,
            title: '正在读取资料',
            message: '演示加载状态 · 可在下方切换',
            loading: true,
          )
        else if (state == 'error')
          StatePanel(
            icon: Icons.cloud_off_outlined,
            title: '暂时无法读取资料',
            message: '界面预览状态，已保存的加密资料不受影响。',
            action: '重新加载',
            onAction: () => setState(() => state = 'ready'),
          )
        else if (state == 'empty' || result.isEmpty)
          StatePanel(
            icon: Icons.folder_open_outlined,
            title: '还没有找到资料',
            message: '试试其他关键词，或记录一份新资料。',
            action: '新建资料',
            onAction: widget.create,
          )
        else
          ...result.map((e) => ItemTile(e, onTap: () => widget.detail(e))),
        const SizedBox(height: 18),
        if (!kReleaseMode)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('界面状态预览', style: Theme.of(context).textTheme.bodySmall),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in {
                    'ready': '正常',
                    'loading': '加载',
                    'empty': '空状态',
                    'error': '错误',
                  }.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: state == entry.key,
                      onSelected: (_) => setState(() => state = entry.key),
                    ),
                ],
              ),
            ],
          ),
        const PrivacyNotice(),
      ],
    );
  }

  Widget _chip(String title, bool selected, VoidCallback tap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(title, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) => tap(),
      showCheckmark: false,
    ),
  );
}
