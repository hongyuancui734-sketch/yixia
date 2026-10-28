import 'dart:async';

import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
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
      feedback(context, '请填写邮箱地址；QQ 还需填写专用授权码。');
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
      feedback(context, '邮箱配置已加密保存；请在验证码中心读取验证连接。');
    }
  }

  Future<void> remove(MailAccount account) async {
    if (!await confirmAction(
      context,
      title: '解除邮箱连接？',
      message: account.provider == 'Gmail'
          ? '将请求 Google 撤销授权，并删除本地连接。'
          : '删除本地授权码。QQ 服务端授权码请到邮箱设置撤销。',
      action: '解除连接',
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
      if (mounted) feedback(context, '撤销未成功，请在 Google 账号第三方授权页面撤销后重试。');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('邮箱授权管理', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 10),
      const Text('Gmail 使用系统 OAuth，只读邮件；QQ 使用 IMAP TLS 和专用授权码。'),
      const SectionTitle('已配置邮箱'),
      for (final a in accounts(widget.vault))
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.alternate_email),
          title: Text(a.email),
          subtitle: Text('${a.provider} · 读取时验证授权'),
          trailing: IconButton(
            tooltip: '解除连接',
            onPressed: busy ? null : () => remove(a),
            icon: const Icon(Icons.link_off),
          ),
        ),
      const SectionTitle('添加或更新'),
      DropdownButtonFormField<String>(
        initialValue: provider,
        items: [
          'Gmail',
          'QQ',
        ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => provider = v!),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: email,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(labelText: '邮箱地址'),
      ),
      if (provider == 'QQ') ...[
        const SizedBox(height: 16),
        TextField(
          controller: secret,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(labelText: 'IMAP 专用授权码（不是 QQ 密码）'),
        ),
      ],
      const SizedBox(height: 18),
      FilledButton(onPressed: save, child: const Text('加密保存邮箱配置')),
      const SizedBox(height: 18),
      const Text(
        'Gmail 前置设置：Google Cloud 启用 Gmail API，注册此 App 的 Android OAuth 客户端（包名与签名 SHA-1），把自己的邮箱加入测试用户。设备需要 Google Play 服务。详见交付操作清单。',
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
  });
  final VaultRepository vault;
  final ValueChanged<String> open;
  final ValueChanged<VaultItem> review;
  final bool tasksOnly;
  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  final service = MailService();
  final List<SecurityMail> messages = [];
  final Map<String, String> states = {};
  bool busy = false;
  String filter = '全部';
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
            states[account.email] = '完成系统授权后重新解锁，再次读取。';
            continue;
          }
          data = await service.gmail(account, auth['token'] as String);
        } else {
          data = await service.qq(account);
        }
        if (!mounted) break;
        messages.addAll(data);
        states[account.email] = '读取成功 · ${data.length} 封相关邮件';
      } on ServiceFailure catch (e) {
        if (mounted) states[account.email] = e.message;
      } catch (_) {
        if (mounted) {
          states[account.email] = '授权未完成。请检查 Google Play 服务和 OAuth 配置，然后重试。';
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
                '发件人：${mail.sender}\n邮箱：${mail.account}\n${mail.received.toLocal()}',
              ),
              const SizedBox(height: 16),
              Text(mail.text),
              for (final link in mail.links)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('链接域名：${Uri.tryParse(link)?.host ?? "未知"}'),
                      TextButton(
                        onPressed: () async {
                          await SecureClipboard.copy(link);
                          if (ctx.mounted) feedback(ctx, '链接已复制，请先核对发件人和域名');
                        },
                        child: const Text('复制此验证链接'),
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
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = messages
        .where(
          (m) =>
              (filter == '全部' || m.account == filter) &&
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
                widget.tasksOnly ? '待处理事项' : '验证码与安全中心',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: '邮箱授权管理',
              onPressed: () => widget.open('mail'),
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text('仅本次解锁会话保留。验证码可能已失效，以服务端为准。'),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: busy ? null : refresh,
          icon: const Icon(Icons.refresh),
          label: Text(busy ? '正在读取…' : '读取最新邮件 / 重新授权'),
        ),
        const SizedBox(height: 16),
        if (accounts(widget.vault).isEmpty)
          StatePanel(
            icon: Icons.mail_outline,
            title: '尚未连接邮箱',
            message: '添加自己的 Gmail 或 QQ 邮箱后读取。',
            action: '添加邮箱',
            onAction: () => widget.open('mail'),
          ),
        if (accounts(widget.vault).isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: filter,
            items: ['全部', ...accounts(widget.vault).map((a) => a.email).toSet()]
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
              '${s.key}：${s.value}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (!busy && visible.isEmpty && states.isNotEmpty)
          const StatePanel(
            icon: Icons.mark_email_read_outlined,
            title: '没有相关邮件',
            message: '读取最近 2 天、最多 30 封邮件；不会下载远程图片或执行邮件内容。',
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
                      Pill(mail.category),
                      if (mail.code != null)
                        Pill(
                          mail.expired ? '可能已过期' : '最近收到',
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
                    '${mail.sender}\n${mail.account} · ${mail.received.toLocal()}',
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
                          tooltip: '复制验证码',
                          onPressed: () async {
                            await SecureClipboard.copy(mail.code!);
                            if (context.mounted) {
                              feedback(context, '已复制，30 秒后自动清除');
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
                        child: const Text('查看邮件与链接'),
                      ),
                      if (mail.category == '注册成功')
                        TextButton(
                          onPressed: () => widget.review(
                            VaultItem(
                              id: widget.vault.newId(),
                              title: '待核对 · ${mail.subject}'.substring(
                                0,
                                ('待核对 · ${mail.subject}').length.clamp(0, 160),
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
                          child: const Text('核对并创建账号'),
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
                          child: const Text('标记已处理'),
                        ),
                      if (mail.category == '密码重置')
                        TextButton(
                          onPressed: () => widget.open('library'),
                          child: const Text('检查资料库记录'),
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
