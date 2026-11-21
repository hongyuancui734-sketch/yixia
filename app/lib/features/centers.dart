import '../localization.dart';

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
              tooltip: copy.centersBackDetail,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            Expanded(
              child: Text(
                copy.centersTitle,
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
              Pill(copy.centersCurrentVersion, color: Palette.mint),
              const SizedBox(height: 12),
              Text(
                current.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                copy.historyVersionFields(
                  (current.revision).toString(),
                  (current.fields.length).toString(),
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        SectionTitle(copy.centersVersionsSection),
        if (versions.isEmpty)
          StatePanel(
            icon: Icons.history_rounded,
            title: copy.centersEmptyTitle,
            message: copy.centersEmptyMessage,
          ),
        ...versions.map(
          (v) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.historyVersionTitle(v.revision.toString(), v.title),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    copy.centersDifferenceSummary((_difference(current, v)).toString()),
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
                    label: Text(copy.centersCompareFields),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      if (await confirmAction(
                            context,
                            title: copy.centersRestoreTitle((v.revision).toString()),
                            message: copy.centersRestoreDisclosure,
                            action: copy.centersConfirmRestore,
                          ) &&
                          context.mounted) {
                        if (runVaultAction(
                          context,
                          () => vault.restore(id, v),
                        )) {
                          feedback(context, copy.centersRestored);
                        }
                      }
                    },
                    child: Text(copy.centersRestoreVersion),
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
                    title: copy.centersClearTitle,
                    message: copy.centersClearDisclosure,
                    action: copy.centersClearAction,
                    destructive: true,
                  ) &&
                  context.mounted) {
                runVaultAction(context, () => vault.clearHistory(id));
              }
            },
            child: Text(copy.centersClearHistory),
          ),
        const PrivacyNotice(),
      ],
    );
  }

  String _difference(VaultItem a, VaultItem b) {
    final labels = {
      if (a.title != b.title) copy.centersNameChanged,
      if (a.kind != b.kind) copy.centersKindChanged,
      if (a.tags.join() != b.tags.join()) copy.centersTagsChanged,
      for (final k in {...a.fields.keys, ...b.fields.keys})
        if (a.fields[k] != b.fields[k]) k,
    };
    return labels.isEmpty
        ? copy.centersIdentical
        : copy.historyChanges((labels.join('、')).toString());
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
      copy.centersNameChanged: a.title,
      copy.centersKindChanged: a.kind.label,
      copy.centersTagsChanged: a.tags.join('，'),
      ...a.fields,
    };
    final after = {
      copy.centersNameChanged: b.title,
      copy.centersKindChanged: b.kind.label,
      copy.centersTagsChanged: b.tags.join('，'),
      ...b.fields,
    };
    return AlertDialog(
      title: Text(
        copy.historyCompareTitle(a.revision.toString(), b.revision.toString()),
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(copy.centersRevealSensitive),
                value: reveal,
                onChanged: (value) => setState(() => reveal = value),
              ),
              for (final label in {...before.keys, ...after.keys}) ...[
                const Divider(),
                Text(
                  copy.centersFieldChange(
                    (label).toString(),
                    (before[label] != after[label] ? copy.centersChangedIndicator : '')
                        .toString(),
                  ),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                SelectableText(
                  copy.centersBeforeValue(
                    (!reveal && (a.isSensitive(label) || b.isSensitive(label))
                            ? '••••••'
                            : before[label] ?? copy.centersMissingBefore)
                        .toString(),
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  copy.centersAfterValue(
                    (!reveal && (a.isSensitive(label) || b.isSensitive(label))
                            ? '••••••'
                            : after[label] ?? copy.centersMissingBefore)
                        .toString(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(copy.centersCloseCompare),
        ),
      ],
    );
  }
}
