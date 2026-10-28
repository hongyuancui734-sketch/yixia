import 'package:flutter/material.dart';

import 'data/vault_repository.dart';
import 'application/vault_controller.dart';
import 'design/components.dart';
import 'design/theme.dart';
import 'domain/vault_item.dart';
import 'features/home.dart';
import 'features/library.dart';
import 'features/detail.dart';
import 'features/editor.dart';
import 'features/settings.dart';
import 'features/centers.dart';
import 'features/ai_page.dart';
import 'features/mail_page.dart';
import 'features/backup_page.dart';
import 'features/autofill_page.dart';
import 'platform/platform_bridge.dart';

import 'dart:typed_data';

class YixiaApp extends StatefulWidget {
  const YixiaApp({super.key, required this.controller, this.initialPage});
  final VaultController controller;
  final String? initialPage;
  @override
  State<YixiaApp> createState() => _YixiaAppState();
}

class _YixiaAppState extends State<YixiaApp> with WidgetsBindingObserver {
  late final VaultRepository vault;
  late final ModelPreferences preferences;
  VaultItem? draft;
  String aiText = '';
  int aiInputRevision = 0;
  int mailAuthorizationRevision = 0;
  bool receivingPending = false;
  Uint8List? incomingImage, incomingBackup;
  String imageMime = 'image/jpeg';
  Map<String, dynamic> fillTarget = {};
  String? handoffMessage;
  final scroll = ScrollController();
  late String page;
  String itemId = '', query = '';
  bool light = false;
  final List<String> stack = [];
  static const nav = [
    ('home', '首页', Icons.grid_view_rounded),
    ('library', '私人资料库', Icons.folder_outlined),
    ('assistant', 'AI 智能助手', Icons.auto_awesome_outlined),
    ('security', '验证码中心', Icons.shield_outlined),
    ('settings', '设置', Icons.tune_rounded),
  ];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PlatformBridge.channel.setMethodCallHandler((call) async {
      if (call.method == 'pendingAvailable') await receivePending();
    });
    vault = widget.controller.repository!;
    preferences = ModelPreferences(vault);
    WidgetsBinding.instance.addPostFrameCallback((_) => receivePending());
    itemId = vault.items.firstOrNull?.id ?? '';
    light = vault.settings['light'] as bool? ?? false;
    const allowed = [
      'home',
      'library',
      'detail',
      'assistant',
      'security',
      'settings',
      'tasks',
      'models',
      'mail',
      'image',
      'new',
      'history',
      'backup',
      'autofill',
    ];
    final start = widget.initialPage ?? 'home';
    page = allowed.contains(start) ? start : 'home';
    vault.addListener(refresh);
    preferences.addListener(refresh);
  }

  Future<void> receivePending() async {
    widget.controller.checkDeadline();
    if (!mounted ||
        receivingPending ||
        widget.controller.status != VaultStatus.unlocked ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    receivingPending = true;
    final Map<String, dynamic>? pending;
    try {
      pending = await PlatformBridge.pending();
    } finally {
      receivingPending = false;
    }
    if (pending == null) return;
    if (!mounted || widget.controller.status != VaultStatus.unlocked) {
      final bytes = pending['bytes'];
      if (bytes is Uint8List) bytes.fillRange(0, bytes.length, 0);
      return;
    }
    if (pending['type'] == 'text') {
      aiInputRevision++;
      aiText = pending['text'] as String? ?? '';
      open('assistant');
    } else if (pending['type'] == 'image') {
      aiInputRevision++;
      incomingImage = pending['bytes'] as Uint8List?;
      imageMime = pending['mime'] as String? ?? 'image/jpeg';
      open('image', keepImage: true);
    } else if (pending['type'] == 'autofill') {
      fillTarget = pending;
      open('autofill');
    } else if (pending['type'] == 'capture') {
      review(
        VaultItem(
          id: vault.newId(),
          title: (pending['domain'] as String? ?? '') != ''
              ? pending['domain'] as String
              : pending['package'] as String,
          kind: ItemKind.account,
          fields: {
            '账号': pending['username'] as String,
            '密码': pending['password'] as String,
            '网站': pending['domain'] as String,
            '应用包名': pending['package'] as String,
          },
        ),
      );
    } else if (pending['type'] == 'error') {
      final message = pending['text'] as String?;
      setState(() => handoffMessage = message);
    } else if (pending['type'] == 'backup') {
      incomingBackup = pending['bytes'] as Uint8List?;
      open('backup');
    } else if (pending['type'] == 'gmail') {
      mailAuthorizationRevision++;
      open('security');
    } else if (pending['type'] == 'notice') {
      handoffMessage = pending['text'] as String?;
      open('backup');
    } else if (pending['type'] == 'shortcut') {
      open(pending['page'] as String? ?? 'home');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) receivePending();
  }

  void review(VaultItem item) {
    draft = item;
    open('new', keepDraft: true);
  }

  void refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    PlatformBridge.channel.setMethodCallHandler(null);
    vault.removeListener(refresh);
    preferences.removeListener(refresh);
    preferences.dispose();
    incomingImage?.fillRange(0, incomingImage!.length, 0);
    scroll.dispose();
    super.dispose();
  }

  void open(String value, {bool keepDraft = false, bool keepImage = false}) {
    if (value == 'new' && !keepDraft) draft = null;
    if (!keepImage && page != value && ['assistant', 'image'].contains(page)) {
      incomingImage = null;
    }
    if (nav.any((n) => n.$1 == value)) {
      stack.clear();
    } else if (value != page) {
      stack.add(page);
    }
    setState(() => page = value);
    if (scroll.hasClients) {
      scroll.jumpTo(0);
    }
  }

  void back() {
    final target = stack.isEmpty ? 'home' : stack.removeLast();
    setState(() => page = target);
    if (scroll.hasClients) {
      scroll.jumpTo(0);
    }
  }

  void showDetail(VaultItem item) {
    itemId = item.id;
    open('detail');
  }

  String get active =>
      ['detail', 'edit', 'new', 'history', 'autofill'].contains(page)
      ? 'library'
      : ['mail', 'models', 'backup'].contains(page)
      ? 'settings'
      : page == 'tasks' || page == 'image'
      ? 'assistant'
      : page;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '忆匣 · 私人信息保险箱',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: light ? ThemeMode.light : ThemeMode.dark,
    home: Builder(
      builder: (context) => LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 900,
              large = constraints.maxWidth >= 1250;
          return PopScope(
            canPop: page == 'home',
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) {
                back();
              }
            },
            child: Scaffold(
              body: SafeArea(
                child: Row(
                  children: [
                    if (desktop) _sidebar(context),
                    Expanded(
                      child: Column(
                        children: [
                          _topbar(context, desktop),
                          Expanded(
                            child: SingleChildScrollView(
                              controller: scroll,
                              padding: EdgeInsets.symmetric(
                                horizontal: desktop ? 36 : 22,
                                vertical: desktop ? 28 : 20,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 840,
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 180),
                                    child: KeyedSubtree(
                                      key: ValueKey(
                                        '$page${page == 'detail' ? itemId : ''}',
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (handoffMessage != null)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 16,
                                              ),
                                              child: Text(handoffMessage!),
                                            ),
                                          _page(context),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (large) _aside(context),
                  ],
                ),
              ),
              bottomNavigationBar: desktop
                  ? null
                  : NavigationBar(
                      height: 72,
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      selectedIndex: nav
                          .indexWhere((n) => n.$1 == active)
                          .clamp(0, 4),
                      onDestinationSelected: (i) {
                        query = '';
                        open(nav[i].$1);
                      },
                      destinations: nav
                          .map(
                            (n) => NavigationDestination(
                              icon: Icon(n.$3, size: 22),
                              label: n.$1 == 'library'
                                  ? '资料库'
                                  : n.$1 == 'assistant'
                                  ? '助手'
                                  : n.$1 == 'security'
                                  ? '验证码'
                                  : n.$2,
                            ),
                          )
                          .toList(),
                    ),
            ),
          );
        },
      ),
    ),
  );
  Widget _page(BuildContext context) => switch (page) {
    'home' => HomePage(
      vault: vault,
      open: open,
      detail: showDetail,
      create: () => open('new'),
      search: (q) {
        if (q.startsWith('记住') || q.contains('整理')) {
          aiText = q;
          open('assistant');
          return;
        }
        query = q;
        open('library');
      },
    ),
    'library' => LibraryPage(
      vault: vault,
      detail: showDetail,
      create: () => open('new'),
      initialQuery: query,
    ),
    'detail' => DetailPage(
      vault: vault,
      id: itemId,
      edit: () => open('edit'),
      back: () => open('library'),
      history: () => open('history'),
    ),
    'new' || 'edit' => EditorPage(
      item: page == 'edit' ? vault.byId(itemId) : draft,
      newId: vault.newId,
      back: back,
      save: (item) {
        if (!runVaultAction(context, () => vault.save(item))) return;
        stack.clear();
        page = 'library';
        showDetail(vault.byId(item.id));
        draft = null;
        feedback(context, '资料已加密保存');
      },
    ),
    'history' => HistoryPage(
      vault: vault,
      id: itemId,
      back: () => open('detail'),
    ),
    'assistant' || 'image' => AiPage(
      key: ValueKey(aiInputRevision),
      vault: vault,
      review: review,
      initialText: aiText,
      rememberText: (value) => aiText = value,
      imageMode: page == 'image',
      image: incomingImage,
      mime: imageMime,
    ),
    'security' => SecurityPage(
      key: ValueKey(mailAuthorizationRevision),
      vault: vault,
      open: open,
      review: review,
    ),
    'mail' => MailPage(vault: vault),
    'tasks' => SecurityPage(
      vault: vault,
      open: open,
      review: review,
      tasksOnly: true,
    ),
    'autofill' => AutofillPage(vault: vault, target: fillTarget),
    'backup' => BackupPage(vault: vault, incoming: incomingBackup),
    'models' => ModelPage(preferences: preferences),
    _ => SettingsPage(
      controller: widget.controller,
      light: light,
      changeTheme: () {
        if (runVaultAction(
          context,
          () => vault.updateSettings({'light': !light}),
        )) {
          setState(() => light = !light);
        }
      },
      preferences: preferences,
      open: open,
    ),
  };
  Widget _topbar(BuildContext context, bool desktop) => Container(
    height: 68,
    padding: EdgeInsets.symmetric(horizontal: desktop ? 36 : 22),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant
              .withValues(alpha: .7),
        ),
      ),
    ),
    child: Row(
      children: [
        if (!desktop) ...[
          const _BrandIcon(size: 32),
          const SizedBox(width: 9),
          Text('忆匣', style: Theme.of(context).textTheme.titleLarge),
        ],
        if (desktop)
          Text(
            '个人空间  /  ${nav.where((n) => n.$1 == active).firstOrNull?.$2 ?? '首页'}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        const Spacer(),
        const Pill(
          '已加密',
          color: Palette.mint,
          icon: Icons.lock_outline_rounded,
        ),
        if (desktop || MediaQuery.sizeOf(context).width >= 360) ...[
          const SizedBox(width: 12),
          IconButton(
            tooltip: '立即锁定',
            onPressed: widget.controller.lock,
            icon: const Icon(Icons.lock_outline_rounded, size: 20),
          ),
        ],
      ],
    ),
  );
  Widget _sidebar(BuildContext context) => Container(
    width: 226,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface.withValues(alpha: .5),
      border: Border(
        right: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    ),
    child: _RailColumn(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Row(
            children: [
              const _BrandIcon(size: 40),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('忆匣', style: Theme.of(context).textTheme.titleLarge),
                  const Text(
                    'Y I X I A',
                    style: TextStyle(
                      fontSize: 9,
                      color: Palette.muted,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 44),
        Padding(
          padding: const EdgeInsets.only(left: 14, bottom: 14),
          child: Text('我的空间', style: Theme.of(context).textTheme.bodySmall),
        ),
        ...nav.take(4).map((n) => _navTile(context, n.$1, n.$2, n.$3)),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 14),
        _navTile(context, 'tasks', '待处理事项', Icons.fact_check_outlined),
        const Spacer(),
        Surface(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.privacy_tip_outlined,
                size: 22,
                color: Palette.mint,
              ),
              const SizedBox(height: 10),
              const Text(
                '隐私，从边界开始',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                '本地加密保存\n闲置超时自动锁定',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontSize: 10),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _navTile(context, 'settings', '安全与同步', Icons.tune_rounded),
        const SizedBox(height: 8),
        Center(
          child: Text(
            '忆匣  1.0.1  ·  LOCAL VAULT',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 9),
          ),
        ),
      ],
    ),
  );
  Widget _navTile(
    BuildContext context,
    String id,
    String label,
    IconData icon,
  ) {
    final selected = page == id || (id == 'library' && active == 'library');
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected
            ? Palette.accent.withValues(alpha: .12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          dense: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          leading: Icon(
            icon,
            size: 20,
            color: selected ? Palette.accent : Palette.muted,
          ),
          title: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: selected ? Theme.of(context).colorScheme.primary : null,
            ),
          ),
          onTap: () {
            query = '';
            open(id);
          },
        ),
      ),
    );
  }

  Widget _aside(BuildContext context) => Container(
    width: 282,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      border: Border(
        left: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    ),
    child: _RailColumn(
      children: [
        const SizedBox(height: 13),
        const Row(
          children: [
            Icon(Icons.bubble_chart_outlined, size: 18, color: Palette.accent),
            SizedBox(width: 9),
            Text(
              '空间概览',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('收好生活的每一面', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 18),
              for (final kind in ItemKind.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      Icon(kind.icon, color: kind.color, size: 17),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          kind.label,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      Text(
                        '${vault.items.where((e) => e.kind == kind).length}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Palette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          '使用小贴士',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Text(
          '给资料加上标签，下次寻找时会更轻松。\n\n每一次修改与恢复，都需要经过你的确认。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const Spacer(),
        const Divider(),
        const SizedBox(height: 18),
        const Pill('离线可用', color: Palette.mint, icon: Icons.laptop_outlined),
        const SizedBox(height: 12),
        Text(
          vault.settings['syncConfig'] == null
              ? '本地加密已启用\n可在设置中连接同步'
              : '本地加密已启用\nWebDAV 手动同步已配置',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class _BrandIcon extends StatelessWidget {
  const _BrandIcon({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFAAA7FA), Color(0xFF777BCB)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(size * .3),
    ),
    child: Icon(
      Icons.all_inbox_rounded,
      size: size * .58,
      color: const Color(0xFF171C36),
    ),
  );
}

class _RailColumn extends StatelessWidget {
  const _RailColumn({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    ),
  );
}
