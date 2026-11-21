import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
import '../design/theme.dart';
import '../localization.dart';
import '../utils/time_format.dart';

class TrashPage extends StatelessWidget {
  const TrashPage({super.key, required this.vault});
  final VaultRepository vault;

  Future<void> remove(BuildContext context, {String? id}) async {
    if (!await confirmAction(
      context,
      title: id == null ? copy.trashEmptyQuestion : copy.trashDeleteQuestion,
      message: id == null ? copy.trashEmptyWarning : copy.trashDeleteWarning,
      action: id == null ? copy.trashEmptyAction : copy.trashDeleteForever,
      destructive: true,
    )) {
      return;
    }
    if (!context.mounted) return;
    if (runVaultAction(context, () {
      if (id == null) {
        vault.emptyTrash();
      } else {
        vault.permanentlyDelete(id);
      }
    })) {
      feedback(context, copy.trashDeleted);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: vault,
    builder: (context, _) {
      final items = vault.trashItems;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(copy.trashTitle, subtitle: copy.trashDescription),
          const SizedBox(height: Space.lg),
          AppButtons.secondary(
            onPressed: items.isEmpty ? null : () => remove(context),
            child: Text(copy.trashEmptyAction),
          ),
          const SizedBox(height: Space.lg),
          if (items.isEmpty)
            StatePanel(
              icon: Icons.delete_outline,
              title: copy.trashEmpty,
              message: copy.trashEmptyMessage,
            ),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.lg),
              child: Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      copy.trashDeletedAt(
                        formatStoredTime(
                          vault.deletedAt(item.id).toIso8601String(),
                        ),
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: Space.md),
                    Wrap(
                      spacing: Space.md,
                      runSpacing: Space.sm,
                      children: [
                        AppButtons.secondary(
                          onPressed: () {
                            if (runVaultAction(
                              context,
                              () => vault.restoreTrash(item.id),
                            )) {
                              feedback(context, copy.trashRestored);
                            }
                          },
                          child: Text(copy.trashRestore),
                        ),
                        AppButtons.text(
                          onPressed: () => remove(context, id: item.id),
                          child: Text(copy.trashDeleteForever),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
