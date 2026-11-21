import '../localization.dart';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
import '../design/theme.dart';
import '../domain/vault_item.dart';

enum LibrarySort { recent, title, oldest }

class LibraryViewState {
  String query = '';
  ItemKind? kind;
  bool favorites = false;
  LibrarySort sort = LibrarySort.recent;
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({
    super.key,
    required this.vault,
    required this.detail,
    required this.create,
    this.initialQuery = '',
    this.viewState,
    this.aiSearch,
    this.openTrash,
  });
  final VaultRepository vault;
  final ValueChanged<VaultItem> detail;
  final VoidCallback create;
  final VoidCallback? openTrash;
  final String initialQuery;
  final LibraryViewState? viewState;
  final ValueChanged<String>? aiSearch;
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late final TextEditingController query;
  late final view = widget.viewState ?? LibraryViewState();
  ItemKind? get kind => view.kind;
  set kind(ItemKind? value) => view.kind = value;
  bool get favorites => view.favorites;
  set favorites(bool value) => view.favorites = value;
  String state = 'ready';
  @override
  void initState() {
    super.initState();
    query = TextEditingController(
      text: widget.viewState?.query ?? widget.initialQuery,
    );
    query.addListener(() => view.query = query.text);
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
    result.sort(
      (a, b) => switch (view.sort) {
        LibrarySort.title => a.title.compareTo(b.title),
        LibrarySort.oldest => a.updated.compareTo(b.updated),
        LibrarySort.recent => b.updated.compareTo(a.updated),
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          copy.libraryTitle,
          subtitle: copy.librarySubtitle,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.openTrash != null)
                IconButton(
                  tooltip: copy.trashTitle,
                  onPressed: widget.openTrash,
                  icon: const Icon(Icons.delete_outline),
                ),
              IconButton(
                tooltip: copy.libraryCreateTooltip,
                onPressed: widget.create,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.xl),
        Surface(
          child: Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                color: Theme.of(context).colorScheme.primary,
                size: 30,
              ),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.libraryItemCount(
                        (widget.vault.items.length).toString(),
                      ),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      copy.libraryLocalOnly,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Pill(copy.libraryEncrypted),
            ],
          ),
        ),
        const SizedBox(height: Space.xl),
        AppInputs.text(
          controller: query,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded, size: 21),
            hintText: copy.librarySearchHint,
            hintStyle: Theme.of(context).textTheme.bodySmall,
            suffixIcon: query.text.isEmpty
                ? null
                : IconButton(
                    tooltip: copy.libraryClearSearch,
                    onPressed: () => setState(query.clear),
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        if (widget.aiSearch != null)
          AppButtons.text(
            onPressed: () => widget.aiSearch!(query.text),
            child: Text(copy.aiModeSearch),
          ),
        const SizedBox(height: Space.lg),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip(
                copy.libraryAllItems,
                kind == null && !favorites,
                () => setState(() {
                  kind = null;
                  favorites = false;
                }),
              ),
              _chip(
                copy.libraryFavorites,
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
          copy.libraryResultCount((result.length).toString()),
          action: switch (view.sort) {
            LibrarySort.recent => copy.librarySortRecent,
            LibrarySort.title => copy.librarySortTitle,
            LibrarySort.oldest => copy.librarySortOldest,
          },
          onTap: () async {
            final value = await showDialog<LibrarySort>(
              context: context,
              builder: (ctx) => SimpleDialog(
                title: Text(copy.librarySortLabel),
                children: [
                  for (final sort in LibrarySort.values)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(ctx, sort),
                      child: Text(switch (sort) {
                        LibrarySort.recent => copy.librarySortRecent,
                        LibrarySort.title => copy.librarySortTitle,
                        LibrarySort.oldest => copy.librarySortOldest,
                      }),
                    ),
                ],
              ),
            );
            if (value != null && mounted) setState(() => view.sort = value);
          },
        ),
        if (state == 'loading')
          StatePanel(
            icon: Icons.hourglass_empty,
            title: copy.libraryLoadingTitle,
            message: copy.libraryLoadingMessage,
            loading: true,
          )
        else if (state == 'error')
          StatePanel(
            icon: Icons.cloud_off_outlined,
            title: copy.libraryErrorTitle,
            message: copy.libraryErrorMessage,
            action: copy.libraryReload,
            onAction: () => setState(() => state = 'ready'),
          )
        else if (state == 'empty' || result.isEmpty)
          StatePanel(
            icon: Icons.folder_open_outlined,
            title: copy.libraryEmptyTitle,
            message: copy.libraryEmptyMessage,
            action: copy.libraryCreateTooltip,
            onAction: widget.create,
          )
        else
          ...result.map((e) => ItemTile(e, onTap: () => widget.detail(e))),
        const SizedBox(height: Space.lg),
        if (!kReleaseMode)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              copy.libraryPreviewTitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            children: [
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final entry in {
                    'ready': copy.libraryReadyState,
                    'loading': copy.libraryLoadingState,
                    'empty': copy.libraryEmptyState,
                    'error': copy.libraryErrorState,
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
    padding: const EdgeInsets.only(right: Space.sm),
    child: ChoiceChip(
      label: Text(title, style: Theme.of(context).textTheme.bodySmall),
      selected: selected,
      onSelected: (_) => tap(),
      showCheckmark: false,
    ),
  );
}
