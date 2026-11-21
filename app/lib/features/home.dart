import '../localization.dart';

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
    this.aiSearch,
  });
  final VaultRepository vault;
  final ValueChanged<String> open, search;
  final ValueChanged<String>? aiSearch;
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
      feedback(context, copy.homeSearchInputRequired);
      return;
    }
    widget.search(q);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Pill(copy.homeEyebrow, icon: Icons.blur_on_rounded),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        Text(
          copy.homeHeading,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: Space.md),
        Text(
          copy.homeSubtitle,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: Space.xl),
        Surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Space.md,
                runSpacing: Space.sm,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome_outlined, size: 18),
                      SizedBox(width: Space.sm),
                      Flexible(
                        child: Text(
                          copy.homeInputHeading,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  Pill(copy.homeLocalSearch),
                ],
              ),
              const SizedBox(height: Space.lg),
              AppInputs.text(
                controller: input,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  hintText: copy.homeInputHint,
                  suffixIcon: IconButton(
                    tooltip: copy.homeSubmitInput,
                    onPressed: submit,
                    icon: Icon(Icons.arrow_upward_rounded),
                  ),
                ),
              ),
              const SizedBox(height: Space.md),
              if (widget.aiSearch != null)
                AppButtons.text(
                  onPressed: () => widget.aiSearch!(input.text),
                  child: Text(copy.aiModeSearch),
                ),
              Text(
                copy.homeInputHelp,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.lg),
        LayoutBuilder(
          builder: (context, constraints) {
            // Keep labels readable at the user's chosen text size, allowing
            // fewer columns instead of shrinking or clipping enlarged text.
            final textScale = MediaQuery.textScalerOf(context).scale(13) / 13;
            final columns =
                ((constraints.maxWidth + Space.md) /
                        (112 * textScale + Space.md))
                    .floor()
                    .clamp(1, 3);
            final width =
                (constraints.maxWidth - (columns - 1) * Space.md) / columns;
            return Wrap(
              spacing: Space.md,
              runSpacing: Space.md,
              children: [
                QuickAction(
                  icon: Icons.add_rounded,
                  label: copy.homeQuickRecord,
                  hint: copy.homeQuickRecordHint,
                  width: width,
                  tap: widget.create,
                ),
                QuickAction(
                  icon: Icons.document_scanner_outlined,
                  label: copy.homeImageRecognition,
                  hint: copy.homeImageRecognitionHint,
                  width: width,
                  tap: () => widget.open('image'),
                ),
                QuickAction(
                  icon: Icons.pin_outlined,
                  label: copy.homeSecurityCodes,
                  hint: copy.homeSecurityCodesHint,
                  width: width,
                  tap: () => widget.open('security'),
                ),
              ],
            );
          },
        ),
        ActionCard(
          icon: Icons.auto_awesome_outlined,
          title: copy.aiModeOrganize,
          subtitle: copy.aiTaskIntroduction,
          onTap: () => widget.open('ai-organize'),
        ),
        ActionCard(
          icon: Icons.fact_check_outlined,
          title: copy.aiModeMaintain,
          subtitle: copy.aiMaintenanceCount(
            widget.vault.items
                .where(
                  (item) => item.templateSpec.fields.any(
                    (field) =>
                        field.required &&
                        (item.displayFields[field.label] ?? '').trim().isEmpty,
                  ),
                )
                .length,
          ),
          onTap: () => widget.open('ai-maintain'),
        ),
        SectionTitle(
          copy.homePendingHeading,
          action: copy.homeViewAll,
          onTap: () => widget.open('tasks'),
        ),
        ActionCard(
          icon: Icons.auto_awesome_outlined,
          title: copy.homeTasksTitle,
          subtitle: copy.homeTasksHint,
          onTap: () => widget.open('tasks'),
        ),
        SectionTitle(
          copy.homeRecentHeading,
          action: copy.homeOpenLibrary,
          onTap: () => widget.open('library'),
        ),
        ...widget.vault.items
            .take(3)
            .map((e) => ItemTile(e, onTap: () => widget.detail(e))),
        if (widget.vault.items.isEmpty)
          StatePanel(
            icon: Icons.inventory_2_outlined,
            title: copy.homeEmptyTitle,
            message: copy.homeEmptyMessage,
            action: copy.homeCreateFirstItem,
            onAction: widget.create,
          ),
        const PrivacyNotice(),
      ],
    );
  }
}
