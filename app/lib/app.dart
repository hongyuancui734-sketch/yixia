import 'dart:convert';

import 'package:flutter/material.dart';

import 'data/vault_repository.dart';
import 'application/vault_controller.dart';
import 'design/components.dart';
import 'design/theme.dart';
import 'domain/vault_item.dart';
import 'domain/templates.dart';
import 'domain/draft_mapping.dart';
import 'features/home.dart';
import 'features/library.dart';
import 'features/trash_page.dart';
import 'features/detail.dart';
import 'features/editor.dart';
import 'features/settings.dart';
import 'features/centers.dart';
import 'features/ai_page.dart';
import 'features/mail_page.dart';
import 'features/backup_page.dart';
import 'features/autofill_page.dart';
import 'features/credential_page.dart';
import 'platform/credential_bridge.dart';
import 'features/autofill_confirmation.dart';
import 'domain/autofill.dart';
import 'platform/platform_bridge.dart';
import 'localization.dart';
import 'services/ai_service.dart';
import 'services/ai_workspace.dart';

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
  AiTask aiTask = AiTask.extract;
  AiWorkspaceResult? aiResult;
  bool aiBusy = false;
  VaultItem? aiSource;
  bool editorDirty = false, confirmingLeave = false, incomingBusy = false;
  final navigator = GlobalKey<NavigatorState>();
  final libraryView = LibraryViewState();
  final offsets = <String, double>{};
  String aiDay = '';
  int aiInputRevision = 0;
  int mailAuthorizationRevision = 0;
  bool receivingPending = false, pendingAgain = false;
  Uint8List? incomingImage, incomingBackup;
  String imageMime = 'image/jpeg';
  Map<String, dynamic> fillTarget = {};
  String? handoffMessage;
  final scroll = ScrollController();
  late String page;
  String itemId = '', query = '';
  bool light = false;
  final List<String> stack = [];
  static final nav = [
    ('home', copy.appNavHome, Icons.grid_view_rounded),
    ('library', copy.appNavLibrary, Icons.folder_outlined),
    ('assistant', copy.appNavAssistant, Icons.auto_awesome_outlined),
    ('security', copy.appNavSecurity, Icons.shield_outlined),
    ('settings', copy.appNavSettings, Icons.tune_rounded),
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
    final service = AiService();
    final workspace = AiWorkspace(vault, service)..prepare();
    aiDay = workspace.day;
    service.close();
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
      'trash',
    ];
    final start = widget.initialPage ?? 'home';
    page = allowed.contains(start) ? start : 'home';
    vault.addListener(refresh);
    preferences.addListener(refresh);
  }

  Future<void> receivePending() async {
    if (receivingPending) {
      pendingAgain = true;
      return;
    }
    receivingPending = true;
    try {
      do {
        pendingAgain = false;
        await processPending();
      } while (mounted && pendingAgain);
    } finally {
      receivingPending = false;
    }
  }

  Future<void> processPending() async {
    widget.controller.checkDeadline();
    if (!mounted ||
        widget.controller.status != VaultStatus.unlocked ||
        (WidgetsBinding.instance.lifecycleState != null &&
            WidgetsBinding.instance.lifecycleState !=
                AppLifecycleState.resumed)) {
      return;
    }
    Map<String, dynamic>? credential;
    try {
      credential = await CredentialBridge.pending();
    } catch (_) {
      if (mounted && widget.controller.status == VaultStatus.unlocked) {
        await showDialog<void>(
          context: navigator.currentState!.overlay!.context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: Text(copy.credentialFailed),
            actions: [
              AppButtons.text(
                onPressed: CredentialBridge.cancel,
                child: Text(copy.commonCancel),
              ),
            ],
          ),
        );
      }
      return;
    }
    if (!mounted || widget.controller.status != VaultStatus.unlocked) return;
    if (credential != null) {
      await navigator.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => CredentialPage(vault: vault, request: credential!),
        ),
      );
      return;
    }
    final pending = await PlatformBridge.pending();
    if (pending == null) return;
    if (!mounted || widget.controller.status != VaultStatus.unlocked) {
      final bytes = pending['bytes'];
      if (bytes is Uint8List) bytes.fillRange(0, bytes.length, 0);
      return;
    }
    if (pending['type'] == 'autofillConfirmation') {
      // Consume before presenting: dismissing, locking or navigating away must
      // not cause this question to appear a second time.
      final more = await PlatformBridge.acknowledgePending(pending);
      pendingAgain = pendingAgain || more;
      if (!mounted || widget.controller.status != VaultStatus.unlocked) return;
      final links = (pending['links'] as List? ?? [])
          .map(
            (value) => AutofillAssociation.fromJson(
              Map<String, dynamic>.from(value as Map),
            ),
          )
          .map(
            (link) => AutofillAssociation(
              packageAppId: link.packageAppId,
              domain: registrableDomain(link.domain),
              role: link.role,
              itemId: link.itemId,
              fieldKey: link.fieldKey,
            ),
          )
          .toList();
      if (links.isNotEmpty) {
        await confirmReturnedAutofill(
          navigator.currentState!.overlay!.context,
          vault,
          AutofillLoginAttempt(links),
        );
      }
      return;
    }
    if (['new', 'edit'].contains(page) ||
        (['assistant', 'image'].contains(page) &&
            !(pending['type'] == 'image' &&
                pending['requested'] == true &&
                !aiBusy) &&
            (aiBusy ||
                aiText.trim().isNotEmpty ||
                aiResult != null ||
                aiSource != null ||
                incomingImage != null))) {
      final bytes = pending['bytes'];
      if (bytes is Uint8List) bytes.fillRange(0, bytes.length, 0);
      setState(() => handoffMessage = copy.handoffWaiting);
      return;
    }
    if (pending['type'] == 'text') {
      await receiveDraft(pending);
    } else if (pending['type'] == 'image') {
      aiInputRevision++;
      incomingImage = pending['bytes'] as Uint8List?;
      imageMime = pending['mime'] as String? ?? 'image/jpeg';
      aiResult = null;
      open('image', keepImage: true, keepDraft: pending['requested'] == true);
    } else if (pending['type'] == 'autofill') {
      fillTarget = pending;
      open('autofill');
    } else if (pending['type'] == 'capture') {
      handoffMessage = copy.autofillNewLogin;
      await receiveDraft(pending);
    } else if (pending['type'] == 'error') {
      final message = pending['text'] as String?;
      setState(() => handoffMessage = message);
    } else if (pending['type'] == 'backup') {
      incomingBackup?.fillRange(0, incomingBackup!.length, 0);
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
    if (mounted && widget.controller.status == VaultStatus.unlocked) {
      final hasMore = await PlatformBridge.acknowledgePending(pending);
      pendingAgain = pendingAgain || hasMore;
    }
  }

  Future<void> receiveDraft(Map<String, dynamic> source) async {
    var item = buildIncomingDraft(source, vault.newId());
    if (incomingNeedsAi(source, item)) {
      final service = AiService();
      final config = AiConfig.fromJson(
        Map<String, dynamic>.from(vault.settings['textConfig'] as Map? ?? {}),
      );
      setState(() {
        incomingBusy = true;
        handoffMessage = copy.aiExtracting;
      });
      try {
        final workspace = AiWorkspace(vault, service)..prepare();
        final extracted = await service.extract(config, jsonEncode(source));
        if (!mounted || widget.controller.status != VaultStatus.unlocked) {
          return;
        }
        workspace.record('incoming');
        item = mergeAiDraft(
          item,
          extracted.item(item.id),
          raw: source['text'] as String? ?? '',
        );
        handoffMessage = copy.aiReviewNotice;
      } catch (_) {
        if (!mounted || widget.controller.status != VaultStatus.unlocked) {
          return;
        }
        handoffMessage = copy.aiUnavailableKeptDraft;
      } finally {
        service.close();
        if (mounted) setState(() => incomingBusy = false);
      }
    }
    if (mounted && widget.controller.status == VaultStatus.unlocked) {
      review(item);
    }
  }

  void startAi(AiTask task, {String text = '', VaultItem? source}) {
    aiTask = task;
    aiResult = null;
    aiSource = source;
    aiText = text;
    if (source != null && ['new', 'edit'].contains(page)) draft = source;
    editorDirty = false;
    aiInputRevision++;
    open('assistant', keepDraft: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) receivePending();
  }

  void review(VaultItem item) {
    final template = item.template == null
        ? Templates.infer(item.kind, item.fields)
        : item.templateSpec;
    draft = item.copy(
      template: template.id,
      fields: template.canonicalFields(item.fields),
    );
    editorDirty = false;
    if (vault.items.any((value) => value.id == item.id)) {
      itemId = item.id;
      open('edit', keepDraft: true);
    } else {
      open('new', keepDraft: true);
    }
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
    incomingBackup?.fillRange(0, incomingBackup!.length, 0);
    scroll.dispose();
    super.dispose();
  }

  Future<bool> mayLeave() async {
    if (incomingBusy || confirmingLeave) return false;
    if (!editorDirty || !['new', 'edit'].contains(page)) return true;
    final context = navigator.currentState?.overlay?.context;
    if (context == null) return false;
    confirmingLeave = true;
    try {
      final accepted = await confirmAction(
        context,
        title: copy.editorLeaveTitle,
        message: copy.editorLeaveMessage,
        action: copy.editorLeaveAction,
      );
      if (!mounted) return false;
      if (accepted) editorDirty = false;
      return accepted;
    } finally {
      confirmingLeave = false;
    }
  }

  void restoreScroll(String target) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients && page == target) {
        scroll.jumpTo(
          (offsets[target] ?? 0).clamp(0, scroll.position.maxScrollExtent),
        );
      }
    });
  }

  void open(
    String value, {
    bool keepDraft = false,
    bool keepImage = false,
  }) async {
    if (value == 'ai-organize' || value == 'ai-maintain') {
      if (!await mayLeave()) return;
      startAi(value == 'ai-organize' ? AiTask.organize : AiTask.maintain);
      return;
    }
    if (!await mayLeave() || !mounted) return;
    if (scroll.hasClients) offsets[page] = scroll.offset;
    if (['new', 'edit'].contains(value) && !keepDraft) draft = null;
    if (['assistant', 'image'].contains(value) && !keepDraft) {
      aiTask = AiTask.extract;
      aiSource = null;
      aiResult = null;
      aiInputRevision++;
    }
    if (!keepImage && page != value && ['assistant', 'image'].contains(page)) {
      incomingImage = null;
    }
    if (nav.any((n) => n.$1 == value) && !keepDraft) {
      stack.clear();
    } else if (value != page) {
      stack.add(page);
    }
    if (value == 'assistant' || value == 'image' || value == 'models') {
      final service = AiService();
      final workspace = AiWorkspace(vault, service)..prepare();
      if (aiDay != workspace.day) {
        aiText = '';
        aiResult = null;
        aiDay = workspace.day;
        aiInputRevision++;
      }
      service.close();
    }
    setState(() {
      page = value;
      aiBusy = false;
      editorDirty = false;
    });
    restoreScroll(value);
    if (!['new', 'edit'].contains(value)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => receivePending());
    }
  }

  void back() async {
    if (!await mayLeave() || !mounted) return;
    if (scroll.hasClients) offsets[page] = scroll.offset;
    final target = stack.isEmpty ? 'home' : stack.removeLast();
    if (['assistant', 'image'].contains(page) && target != page) {
      incomingImage = null;
    }
    setState(() {
      page = target;
      aiBusy = false;
      editorDirty = ['new', 'edit'].contains(target) && draft != null;
    });
    restoreScroll(target);
    if (!['new', 'edit'].contains(target)) receivePending();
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
    locale: AppLocalization.locale,
    localizationsDelegates: AppLocalization.localizationsDelegates,
    supportedLocales: AppLocalization.supportedLocales,
    navigatorKey: navigator,
    title: copy.appTitle,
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
                                horizontal: Space.page,
                                vertical: Space.xl,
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
                                          if (incomingBusy)
                                            const LinearProgressIndicator(),
                                          AbsorbPointer(
                                            absorbing: incomingBusy,
                                            child: _page(context),
                                          ),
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
                                  ? copy.appShortLibrary
                                  : n.$1 == 'assistant'
                                  ? copy.appShortAssistant
                                  : n.$1 == 'security'
                                  ? copy.appShortSecurity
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
      aiSearch: (text) => startAi(AiTask.search, text: text),
      search: (q) {
        query = q;
        libraryView.query = q;
        open('library');
      },
    ),
    'trash' => TrashPage(vault: vault),
    'library' => LibraryPage(
      vault: vault,
      detail: showDetail,
      create: () => open('new'),
      initialQuery: query,
      viewState: libraryView,
      openTrash: () => open('trash'),
      aiSearch: (text) => startAi(AiTask.search, text: text),
    ),
    'detail' => DetailPage(
      vault: vault,
      id: itemId,
      edit: () => open('edit'),
      back: back,
      assist: () => startAi(AiTask.maintain, source: vault.byId(itemId)),
      history: () => open('history'),
      createRelated: (duplicate) => review(
        relatedDraft(vault.byId(itemId), vault.newId(), duplicate: duplicate),
      ),
    ),
    'new' || 'edit' => EditorPage(
      key: ValueKey('$page:${page == 'edit' ? itemId : draft?.id}'),
      generatorSettings: Map<String, dynamic>.from(
        vault.settings['passwordGenerator'] as Map? ?? const {},
      ),
      rememberGenerator: (value) =>
          vault.updateSettings({'passwordGenerator': value}),
      isDraft: page == 'new',
      item: page == 'edit'
          ? (draft?.id == itemId ? draft : vault.byId(itemId))
          : draft,
      onDirty: () => editorDirty = true,
      assist: (source) => startAi(
        AiTask.extract,
        source: source,
        text: jsonEncode(source.toJson()),
      ),
      newId: vault.newId,
      back: () {
        editorDirty = false;
        back();
      },
      save: (item) {
        if (!runVaultAction(context, () => vault.save(item))) return;
        editorDirty = false;
        stack.clear();
        page = 'library';
        showDetail(vault.byId(item.id));
        draft = null;
        feedback(context, copy.appSaved);
      },
    ),
    'history' => HistoryPage(vault: vault, id: itemId, back: back),
    'assistant' || 'image' => AiPage(
      key: ValueKey(aiInputRevision),
      vault: vault,
      review: (item) {
        handoffMessage = copy.aiReviewNotice;
        review(item);
      },
      initialText: aiText,
      initialTask: aiTask,
      initialResult: aiResult,
      resultsChanged: (value) => aiResult = value,
      taskChanged: (value) => aiTask = value,
      busyChanged: (value) => aiBusy = value,
      sourceDraft: aiSource,
      selectItem: showDetail,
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
      search: (text) {
        libraryView.query = text;
        query = text;
        open('library');
      },
    ),
    'mail' => MailPage(vault: vault),
    'tasks' => SecurityPage(
      vault: vault,
      open: open,
      review: review,
      search: (text) {
        libraryView.query = text;
        query = text;
        open('library');
      },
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
    padding: EdgeInsets.symmetric(horizontal: Space.page),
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
          Text(copy.appName, style: Theme.of(context).textTheme.titleLarge),
        ],
        if (desktop)
          Text(
            copy.appSpaceBreadcrumb(
              (nav.where((n) => n.$1 == active).firstOrNull?.$2 ??
                      copy.appNavHome)
                  .toString(),
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        const Spacer(),
        Pill(
          copy.appEncrypted,
          color: Palette.mint,
          icon: Icons.lock_outline_rounded,
        ),
        if (desktop || MediaQuery.sizeOf(context).width >= 360) ...[
          const SizedBox(width: 12),
          IconButton(
            tooltip: copy.appLockNow,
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
                  Text(
                    copy.appName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    copy.appRomanizedBrand,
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
          child: Text(
            copy.appMySpace,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        ...nav.take(4).map((n) => _navTile(context, n.$1, n.$2, n.$3)),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 14),
        _navTile(context, 'tasks', copy.appTasks, Icons.fact_check_outlined),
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
              Text(
                copy.appPrivacyHeading,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                copy.appPrivacySummary,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontSize: 10),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _navTile(
          context,
          'settings',
          copy.appSecuritySettings,
          Icons.tune_rounded,
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            copy.appVersion,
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
        Row(
          children: [
            Icon(Icons.bubble_chart_outlined, size: 18, color: Palette.accent),
            SizedBox(width: 9),
            Text(
              copy.appOverview,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                copy.appOverviewSubtitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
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
        Text(
          copy.appTipsHeading,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Text(copy.appTips, style: Theme.of(context).textTheme.bodySmall),
        const Spacer(),
        const Divider(),
        const SizedBox(height: 18),
        Pill(
          copy.appOfflineAvailable,
          color: Palette.mint,
          icon: Icons.laptop_outlined,
        ),
        const SizedBox(height: 12),
        Text(
          vault.settings['syncConfig'] == null
              ? copy.appSyncUnconfigured
              : copy.appSyncConfigured,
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

/// Pure mapping; no database write until the user confirms in the editor.
VaultItem buildAutofillSuggestionDraft(
  Map<String, dynamic> source,
  String id,
) => buildIncomingDraft(source, id);
