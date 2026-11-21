import '../localization.dart';
import '../domain/password_health.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
import '../utils/time_format.dart';
import '../design/theme.dart';
import '../domain/vault_item.dart';
import '../platform/platform_bridge.dart';
import '../security/secure_clipboard.dart';
import '../services/mail_service.dart';
import '../services/secure_http.dart';

List<MailAccount> accounts(VaultRepository vault) =>
    (vault.settings['mailAccounts'] as List? ?? [])
        .map((v) => MailAccount.fromJson(Map<String, dynamic>.from(v as Map)))
        .toList();

class MailPage extends StatefulWidget {
  const MailPage({super.key, required this.vault});
  final VaultRepository vault;
  @override
  State<MailPage> createState() => _MailPageState();
}

class _MailPageState extends State<MailPage> {
  final email = TextEditingController(), secret = TextEditingController();
  String provider = 'Gmail';
  bool busy = false;
  @override
  void dispose() {
    email.dispose();
    secret.dispose();
    super.dispose();
  }

  void save() {
    final value = email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value) ||
        (provider == 'QQ' && secret.text.trim().isEmpty)) {
      feedback(context, copy.mailAccountRequired);
      return;
    }
    final current = accounts(widget.vault);
    final old = current
        .where((a) => a.email == value && a.provider == provider)
        .firstOrNull;
    final next = MailAccount(
      id: old?.id ?? widget.vault.newId(),
      provider: provider,
      email: value,
      authorization: provider == 'QQ' ? secret.text.trim() : '',
    );
    if (runVaultAction(
      context,
      () => widget.vault.updateSettings({
        'mailAccounts': [
          ...current.where((a) => a.id != next.id).map((a) => a.toJson()),
          next.toJson(),
        ],
      }),
    )) {
      secret.clear();
      email.clear();
      setState(() {});
      feedback(context, copy.mailConfigSaved);
    }
  }

  Future<void> remove(MailAccount account) async {
    if (!await confirmAction(
      context,
      title: copy.mailDisconnectTitle,
      message: account.provider == 'Gmail'
          ? copy.mailGmailDisconnectDisclosure
          : copy.mailQqDisconnectDisclosure,
      action: copy.mailDisconnect,
    )) {
      return;
    }
    setState(() => busy = true);
    try {
      if (account.provider == 'Gmail') {
        await PlatformBridge.gmailRevoke(account.email);
      }
      if (!mounted) return;
      widget.vault.updateSettings({
        'mailAccounts': accounts(widget.vault)
            .where((a) => a.id != account.id)
            .map((a) => a.toJson())
            .toList(),
      });
      setState(() {});
    } catch (_) {
      if (mounted) feedback(context, copy.mailRevokeFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        copy.mailSettingsTitle,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 10),
      Text(copy.mailSettingsIntroduction),
      SectionTitle(copy.mailConfiguredSection),
      for (final a in accounts(widget.vault))
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.alternate_email),
          title: Text(a.email),
          subtitle: Text(
            copy.mailProviderStatus(
              (a.provider == 'QQ' ? copy.mailProviderQq : a.provider)
                  .toString(),
            ),
          ),
          trailing: IconButton(
            tooltip: copy.mailDisconnect,
            onPressed: busy ? null : () => remove(a),
            icon: const Icon(Icons.link_off),
          ),
        ),
      SectionTitle(copy.mailAddSection),
      DropdownButtonFormField<String>(
        initialValue: provider,
        decoration: InputDecoration(
          labelText: copy.mailProviderLabel,
          helperText: copy.mailProviderHelp,
          helperMaxLines: 3,
        ),
        items: ['Gmail', 'QQ']
            .map(
              (v) => DropdownMenuItem(
                value: v,
                child: Text(
                  v == 'QQ' ? copy.mailProviderQq : copy.mailProviderGmail,
                ),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => provider = v!),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: email,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: copy.mailAddressLabel,
          helperText: copy.mailAddressHelp,
          helperMaxLines: 3,
        ),
      ),
      if (provider == 'QQ') ...[
        const SizedBox(height: 16),
        TextField(
          controller: secret,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: copy.mailAuthorizationLabel,
            helperText: copy.mailAuthorizationHelp,
            helperMaxLines: 3,
          ),
        ),
      ],
      const SizedBox(height: 18),
      FilledButton(onPressed: save, child: Text(copy.mailSaveConfig)),
      const SizedBox(height: 18),
      Text(copy.mailGmailRequirement),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(copy.mailGmailHelpTitle),
        children: [Text(copy.mailGmailDeveloperHelp)],
      ),
      const PrivacyNotice(),
    ],
  );
}

class SecurityPage extends StatefulWidget {
  const SecurityPage({
    super.key,
    required this.vault,
    required this.open,
    required this.review,
    this.tasksOnly = false,
    this.search,
  });
  final VaultRepository vault;
  final ValueChanged<String> open;
  final ValueChanged<VaultItem> review;
  final bool tasksOnly;
  final ValueChanged<String>? search;
  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  final service = MailService();
  final List<SecurityMail> messages = [];
  final Map<String, String> states = {};
  bool busy = false;
  String filter = copy.mailFilterAll;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && accounts(widget.vault).isNotEmpty) refresh();
    });
    timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    service.close();
    messages.clear();
    super.dispose();
  }

  Future<void> refresh() async {
    if (busy) return;
    setState(() {
      busy = true;
      states.clear();
      messages.clear();
    });
    for (final account in accounts(widget.vault)) {
      if (!mounted) break;
      try {
        List<SecurityMail> data;
        if (account.provider == 'Gmail') {
          final auth = await PlatformBridge.gmailAuthorize(account.email);
          if (!mounted) break;
          if (auth['pending'] == true) {
            states[account.email] = copy.mailAuthorizationPending;
            // Keep one system authorization flow active. The return event
            // reloads this page and resumes reading the configured accounts.
            break;
          }
          data = await service.gmail(account, auth['token'] as String);
        } else {
          data = await service.qq(account);
        }
        if (!mounted) break;
        messages.addAll(data);
        states[account.email] = copy.mailReadCount((data.length).toString());
      } on ServiceFailure catch (e) {
        if (mounted) states[account.email] = e.message;
      } catch (_) {
        if (mounted) {
          states[account.email] = copy.mailAuthorizationFailed;
        }
      }
    }
    if (mounted) {
      setState(() {
        messages.sort((a, b) => b.received.compareTo(a.received));
        busy = false;
      });
    }
  }

  Future<void> preview(SecurityMail mail) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(mail.subject),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                copy.mailEnvelope(
                  (mail.sender).toString(),
                  (mail.account).toString(),
                  (formatTime(mail.received)).toString(),
                ),
              ),
              const SizedBox(height: 16),
              Text(mail.text),
              for (final link in mail.links)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.mailLinkDomain(
                          (Uri.tryParse(link)?.host ?? copy.mailUnknownDomain)
                              .toString(),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await SecureClipboard.copy(link);
                          if (ctx.mounted) feedback(ctx, copy.mailLinkCopied);
                        },
                        child: Text(copy.mailCopyLink),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(copy.mailClose),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final health = passwordHealth(widget.vault.items);
    final visible = messages
        .where(
          (m) =>
              (filter == copy.mailFilterAll || m.account == filter) &&
              (!widget.tasksOnly || m.category != '验证码') &&
              !(widget.vault.settings['handledMail'] as List? ?? []).contains(
                '${m.account}:${m.id}',
              ),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.tasksOnly ? copy.mailTasksTitle : copy.mailSecurityTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!widget.tasksOnly) ...[
          SectionTitle(copy.passwordHealthTitle),
          Text(copy.passwordHealthHelp),
          if (health.isEmpty) Text(copy.passwordHealthClear),
          for (final issue in health)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(issue.item.title),
              subtitle: Text(
                issue.reused
                    ? copy.passwordHealthReused
                    : copy.passwordHealthWeak,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => widget.review(issue.item),
            ),
          const SizedBox(height: Space.xl),
        ],
        Text(copy.mailSessionNotice),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: busy ? null : refresh,
          icon: const Icon(Icons.refresh),
          label: Text(busy ? copy.mailReading : copy.mailReadLatest),
        ),
        const SizedBox(height: 16),
        if (accounts(widget.vault).isEmpty)
          StatePanel(
            icon: Icons.mail_outline,
            title: copy.mailNoAccountTitle,
            message: copy.mailNoAccountMessage,
          ),
        if (accounts(widget.vault).isNotEmpty)
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: filter,
            items:
                [
                      copy.mailFilterAll,
                      ...accounts(widget.vault).map((a) => a.email).toSet(),
                    ]
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text(v, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
            onChanged: (v) => setState(() => filter = v!),
          ),
        for (final s in states.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              copy.mailReadState(s.key, s.value),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (!busy && visible.isEmpty && states.isNotEmpty)
          StatePanel(
            icon: Icons.mark_email_read_outlined,
            title: copy.mailEmptyTitle,
            message: copy.mailEmptyMessage,
          ),
        for (final mail in visible)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill(mail.categoryLabel),
                      if (mail.code != null)
                        Pill(
                          mail.expired
                              ? copy.mailPossiblyExpired
                              : copy.mailRecentlyReceived,
                          color: mail.expired ? Palette.muted : Palette.mint,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    mail.subject,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    copy.mailReceivedMetadata(
                      mail.sender,
                      mail.account,
                      formatTime(mail.received),
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (mail.code != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            mail.code!,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: copy.mailCopyCode,
                          onPressed: () async {
                            await SecureClipboard.copy(mail.code!);
                            if (context.mounted) {
                              feedback(context, copy.mailCodeCopied);
                            }
                          },
                          icon: const Icon(Icons.copy),
                        ),
                      ],
                    ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => preview(mail),
                        child: Text(copy.mailViewMail),
                      ),
                      if (mail.category == '注册成功')
                        TextButton(
                          onPressed: () => widget.review(
                            VaultItem(
                              id: widget.vault.newId(),
                              title: copy
                                  .mailPendingTitle((mail.subject).toString())
                                  .substring(
                                    0,
                                    (copy.mailPendingTitle(
                                      (mail.subject).toString(),
                                    )).length.clamp(0, 160),
                                  ),
                              kind: ItemKind.account,
                              fields: {
                                '账号': mail.account,
                                '密码': '',
                                '来源': mail.sender,
                              },
                              tags: const ['待核对'],
                            ),
                          ),
                          child: Text(copy.mailCreateAccount),
                        ),
                      if (mail.category != '验证码')
                        TextButton(
                          onPressed: () {
                            final handled = List<String>.from(
                              widget.vault.settings['handledMail'] as List? ??
                                  [],
                            );
                            handled.remove('${mail.account}:${mail.id}');
                            handled.insert(0, '${mail.account}:${mail.id}');
                            if (runVaultAction(
                              context,
                              () => widget.vault.updateSettings({
                                'handledMail': handled.take(200).toList(),
                              }),
                            )) {
                              setState(() {});
                            }
                          },
                          child: Text(copy.mailMarkProcessed),
                        ),
                      if (mail.category == '密码重置')
                        TextButton(
                          onPressed: () {
                            final search = widget.search;
                            if (search != null) {
                              search(mail.account);
                            } else {
                              widget.open('library');
                            }
                          },
                          child: Text(copy.mailCheckLibrary),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const PrivacyNotice(),
      ],
    );
  }
}
