import '../localization.dart';

import 'package:flutter/material.dart';

import '../security/secure_clipboard.dart';
import '../domain/templates.dart';
import '../utils/time_format.dart';
import '../domain/vault_item.dart';
import '../platform/platform_bridge.dart';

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
    this.createRelated,
    this.assist,
  });
  final VaultRepository vault;
  final String id;
  final ValueChanged<bool>? createRelated;
  final VoidCallback edit, back, history;
  final VoidCallback? assist;
  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final Set<String> visible = {};
  Future<void> copyValue(String label, String value) async {
    await SecureClipboard.copy(value);
    if (mounted) feedback(context, copy.detailCopiedField(label));
  }

  Widget fieldRow(VaultItem item, String key, String value) {
    final spec = item.fieldSpec(key);
    final hidden = item.isSensitive(key) && !visible.contains(key);
    final normalized = spec?.normalize(value) ?? value;
    final canCopy = item.template != 'passkey' && (spec?.copyable ?? true);
    String shown;
    if (hidden) {
      final tail = spec?.type == FieldType.cardNumber
          ? digits(value)
          : spec?.type == FieldType.identityNumber
          ? value.replaceAll(RegExp(r'\s'), '')
          : '';
      shown = tail.length >= 4
          ? copy.templateTail(tail.substring(tail.length - 4))
          : spec?.label == '两步验证备用码' ||
                (item.templateSpec.id == 'recovery_codes' && key == '恢复码')
          ? copy.templateCodeCount(
              value.split('\n').where((v) => v.isNotEmpty).length.toString(),
            )
          : '••••  ••••  ••••';
    } else {
      shown = item.template == 'passkey' && key == '创建时间'
          ? formatStoredTime(value)
          : spec?.display(value) ?? value;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(key, style: Theme.of(context).textTheme.bodySmall),
              ),
              if (item.isSensitive(key))
                IconButton(
                  tooltip: hidden
                      ? copy.detailShowField(key)
                      : copy.detailHideField(key),
                  onPressed: () => setState(() {
                    hidden ? visible.add(key) : visible.remove(key);
                  }),
                  icon: Icon(
                    hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                ),
              if (canCopy)
                IconButton(
                  tooltip: copy.detailCopyField(key),
                  onPressed: () => copyValue(key, normalized),
                  icon: const Icon(Icons.copy_outlined, size: 18),
                ),
            ],
          ),
          if (!hidden &&
              item.templateSpec.id == 'recovery_codes' &&
              key == '恢复码')
            for (final code in value.split('\n').where((v) => v.isNotEmpty))
              Row(
                children: [
                  Expanded(child: Text(code)),
                  IconButton(
                    tooltip: copy.detailCopyField(key),
                    onPressed: () => copyValue(key, code),
                    icon: const Icon(Icons.copy_outlined, size: 18),
                  ),
                  AppButtons.text(
                    onPressed: code.startsWith('[${copy.templateUsed}] ')
                        ? null
                        : () {
                            final updated = value
                                .split('\n')
                                .map(
                                  (line) => line == code
                                      ? '[${copy.templateUsed}] $line'
                                      : line,
                                )
                                .join('\n');
                            runVaultAction(
                              context,
                              () => widget.vault.save(
                                item.copy(
                                  fields: {...item.fields, key: updated},
                                ),
                              ),
                            );
                          },
                    child: Text(copy.templateMarkUsed),
                  ),
                ],
              )
          else if (item.isSensitive(key))
            Text(shown, style: Theme.of(context).textTheme.bodyLarge)
          else
            SelectableText(shown, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }

  Widget fieldsSection(VaultItem item, Iterable<String> keys) {
    final data = item.displayFields;
    final present = keys.where((key) => (data[key] ?? '').isNotEmpty).toList();
    return Surface(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < present.length; i++) ...[
            fieldRow(item, present[i], data[present[i]]!),
            if (i < present.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.vault.byId(widget.id);
    final template = item.templateSpec;
    final data = item.displayFields;
    final core = template.fields
        .where(
          (f) =>
              !f.more ||
              (template.id == 'bank_card' &&
                  f.label == '安全码' &&
                  data['卡种'] == '信用卡'),
        )
        .map((f) => f.label)
        .where((key) => (data[key] ?? '').isNotEmpty)
        .toList();
    final more = data.keys
        .where(
          (key) =>
              template.id != 'passkey' &&
              !core.contains(key) &&
              (data[key] ?? '').isNotEmpty,
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: widget.back,
              tooltip: copy.detailBackLibrary,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            Text(
              copy.detailTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            Pill(copy.detailEncrypted),
          ],
        ),
        const SizedBox(height: Space.xl),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ItemAvatar(item, size: 56),
            const SizedBox(width: Space.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.sm,
                    children: [
                      Pill(item.kind.label, color: item.kind.color),
                      ...item.tags.map(
                        (e) => Pill(copy.detailTag(e), color: Palette.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        Row(
          children: [
            if (template.id != 'passkey')
              Expanded(
                child: AppButtons.primaryIcon(
                  onPressed: widget.edit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(copy.detailEdit),
                ),
              ),
            const SizedBox(width: Space.md),
            IconButton.outlined(
              tooltip: item.favorite
                  ? copy.detailUnfavorite
                  : copy.detailFavorite,
              onPressed: () =>
                  runVaultAction(context, () => widget.vault.favorite(item.id)),
              icon: Icon(
                item.favorite ? Icons.star_rounded : Icons.star_border_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        if (widget.assist != null && template.id != 'passkey')
          AppButtons.secondaryIcon(
            onPressed: widget.assist,
            icon: const Icon(Icons.auto_awesome_outlined),
            label: Text(copy.aiMaintainItem),
          ),
        SectionTitle(copy.templateCore),
        if (core.isNotEmpty) fieldsSection(item, core),
        if (expirationLabel(template, item.fields) case final status?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.md),
            child: Text(
              status,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (template.kind == ItemKind.account &&
            (data['密码'] ?? '').isEmpty &&
            (data['登录方式'] ?? '密码') != '密码')
          Text(copy.templateFederated(data['登录方式']!)),
        if (more.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(copy.templateMore),
            children: [fieldsSection(item, more)],
          ),
        if (template.id == 'bank_card')
          Padding(
            padding: const EdgeInsets.only(top: Space.lg),
            child: AppButtons.secondaryIcon(
              icon: const Icon(Icons.copy_outlined),
              label: Text(copy.templateCopyReceipt),
              onPressed: () async {
                await SecureClipboard.copy(
                  copy.templateReceipt(
                    data['持卡人'] ?? '',
                    digits(data['卡号'] ?? ''),
                    '${data['开户银行'] ?? ''}${data['开户支行'] ?? ''}',
                  ),
                );
                if (context.mounted) {
                  feedback(context, copy.templateCopiedReceipt);
                }
              },
            ),
          ),
        if ((data['客服电话'] ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.md),
            child: AppButtons.secondaryIcon(
              icon: const Icon(Icons.phone_outlined),
              label: Text(copy.templateDial),
              onPressed: () async {
                try {
                  await PlatformBridge.dial(data['客服电话']!);
                } catch (_) {
                  if (context.mounted) {
                    feedback(context, copy.templateOpenFailed);
                  }
                }
              },
            ),
          ),
        if ((data['网站'] ?? '').isNotEmpty &&
            validWebsite(
              const FieldSpec('网站', type: FieldType.url).normalize(data['网站']!),
            ))
          Padding(
            padding: const EdgeInsets.only(top: Space.md),
            child: AppButtons.secondaryIcon(
              icon: const Icon(Icons.open_in_new),
              label: Text(copy.templateOpenWebsite),
              onPressed: () async {
                try {
                  await PlatformBridge.openWebsite(
                    const FieldSpec(
                      '网站',
                      type: FieldType.url,
                    ).normalize(data['网站']!),
                  );
                } catch (_) {
                  if (context.mounted) {
                    feedback(context, copy.templateOpenFailed);
                  }
                }
              },
            ),
          ),
        const SizedBox(height: Space.lg),
        if (template.id != 'passkey')
          Surface(
            padding: const EdgeInsets.all(Space.lg),
            child: Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.detailHistoryHeading,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        copy.detailCurrentVersion((item.revision).toString()),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: copy.detailOpenHistory,
                  onPressed: widget.history,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
        const SizedBox(height: Space.lg),
        if (widget.createRelated != null && template.id != 'passkey')
          Wrap(
            spacing: Space.md,
            runSpacing: Space.sm,
            children: [
              AppButtons.secondaryIcon(
                onPressed: () => widget.createRelated!(false),
                icon: const Icon(Icons.add),
                label: Text(copy.detailCreateRelated),
              ),
              AppButtons.secondaryIcon(
                onPressed: () => widget.createRelated!(true),
                icon: const Icon(Icons.copy),
                label: Text(copy.detailDuplicate),
              ),
            ],
          ),
        const SizedBox(height: Space.lg),
        Text(
          copy.detailTimestamps(
            (item.createdLabel).toString(),
            (item.modifiedLabel).toString(),
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: Space.lg),
        AppButtons.secondaryIcon(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(copy.detailAutofillTitle),
              content: Text(copy.detailAutofillHelp),
              actions: [
                AppButtons.text(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(copy.detailAcknowledge),
                ),
              ],
            ),
          ),
          icon: const Icon(Icons.password_rounded),
          label: Text(copy.detailAutofillLearnMore),
        ),
        const SizedBox(height: Space.lg),
        AppButtons.textIcon(
          onPressed: () async {
            final yes = await confirmAction(
              context,
              title: copy.detailDeleteTitle,
              message: copy.detailDeleteDisclosure,
              action: copy.detailConfirmDelete,
              destructive: true,
            );
            if (yes && context.mounted) {
              if (runVaultAction(context, () => widget.vault.delete(item.id))) {
                widget.back();
                feedback(context, copy.detailDeleted);
              }
            }
          },
          icon: const Icon(Icons.delete_outline, size: 18),
          label: Text(copy.detailDelete),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFD58C9E)),
        ),
        const PrivacyNotice(),
      ],
    );
  }
}
