import '../localization.dart';

import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../domain/autofill.dart';
import '../design/components.dart';
import '../platform/platform_bridge.dart';

class AutofillPage extends StatefulWidget {
  const AutofillPage({super.key, required this.vault, required this.target});
  final VaultRepository vault;
  final Map<String, dynamic> target;
  @override
  State<AutofillPage> createState() => _AutofillPageState();
}

class _AutofillPageState extends State<AutofillPage> {
  bool showAll = false;
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  String get domain => widget.target['domain'] as String? ?? '';
  String get package => widget.target['package'] as String? ?? '';
  Set<String> get roles =>
      (widget.target['roles'] as List?)?.cast<String>().toSet() ??
      {'username', 'password'};
  List<AutofillCandidate> get candidates => autofillCandidates(
    widget.vault.items,
    roles: roles,
    package: package,
    domain: domain,
    associations: widget.vault.autofillAssociations,
    history: widget.vault.autofillAssociations.map((a) => a.itemId).toSet(),
  );
  String reason(AutofillMatch match) => switch (match) {
    AutofillMatch.associated => copy.autofillReasonAssociated,
    AutofillMatch.website => copy.autofillReasonWebsite,
    _ => copy.autofillReasonFrequent,
  };

  Future<void> select(AutofillCandidate candidate) async {
    final item = candidate.item;
    if (!await confirmAction(
      context,
      title: copy.autofillConfirmTitle,
      message: copy.autofillConfirmTarget(
        (package).toString(),
        (domain.isEmpty ? copy.autofillDomainUnavailable : domain).toString(),
        (item.title).toString(),
        (candidate.match == AutofillMatch.associated ||
                    candidate.match == AutofillMatch.website
                ? copy.autofillTargetMatched
                : copy.autofillTargetMismatch)
            .toString(),
      ),
      action: copy.autofillConfirmFill,
    )) {
      return;
    }
    if (!mounted) return;
    try {
      await PlatformBridge.fillFields(
        {
          for (final entry in candidate.fields.entries)
            entry.key:
                item
                    .fieldSpec(entry.value)
                    ?.normalize(item.fields[entry.value]!) ??
                item.fields[entry.value]!,
        },
        references: {'itemId': item.id, 'fields': candidate.fields},
      );
      // Neither delivery nor a platform "success" status authorizes learning.
      // Android returns a reference-only receipt on the next app visit; only
      // the user's answer to that one-shot question may invoke the repository.
    } catch (_) {
      if (mounted) feedback(context, copy.autofillRequestExpired);
    }
  }

  @override
  Widget build(BuildContext context) {
    final values = candidates
        .where(
          (v) =>
              (showAll || v.match.index <= AutofillMatch.website.index) &&
              (search.text.trim().isEmpty || v.item.matches(search.text)),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.autofillChooseAccount,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        Surface(
          child: Text(
            copy.autofillTarget(
              (package).toString(),
              (domain.isEmpty ? copy.autofillDomainUnavailable : domain)
                  .toString(),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AppInputs.text(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: copy.autofillSearch,
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        if (values.isEmpty) Text(copy.autofillNoMatchingAccount),
        for (final candidate in values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.key),
            title: Text(candidate.item.title),
            subtitle: Text(reason(candidate.match)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => select(candidate),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(copy.autofillShowAllAccounts),
          value: showAll,
          onChanged: (v) => setState(() => showAll = v),
        ),
        const PrivacyNotice(),
      ],
    );
  }
}
