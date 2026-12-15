import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import 'book_actions.dart';
import 'book_markdown.dart';
import 'book_tree.dart';
import 'books_providers.dart';

/// Menu lateral estilo Notion (aberto pelo ícone hamburger no topo) para
/// navegar rapidamente entre pastas, books, sub-books e páginas.
class BooksNavigationDrawer extends ConsumerStatefulWidget {
  const BooksNavigationDrawer({
    this.currentNotebookId,
    this.currentPageId,
    super.key,
  });

  final String? currentNotebookId;
  final String? currentPageId;

  @override
  ConsumerState<BooksNavigationDrawer> createState() =>
      _BooksNavigationDrawerState();
}

class _BooksNavigationDrawerState extends ConsumerState<BooksNavigationDrawer> {
  final Set<String> _expanded = {};
  bool _initialized = false;

  void _ensureCurrentExpanded(List<Notebook> allBooks) {
    if (_initialized) return;
    _initialized = true;
    final currentId = widget.currentNotebookId;
    if (currentId == null) return;
    for (final ancestor in ancestorsOfNotebook(currentId, allBooks)) {
      _expanded.add(ancestor.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final space = context.space;
    final booksAsync = ref.watch(booksProvider);

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                space.page,
                space.sm,
                space.sm,
                space.xs,
              ),
              child: Row(
                children: [
                  const Icon(AppIcons.books, size: AppIconSize.standard),
                  SizedBox(width: space.sm),
                  Expanded(
                    child: Text(l10n.navBooks, style: context.text.titleMedium),
                  ),
                  IconButton(
                    tooltip: l10n.booksNewFolder,
                    icon: const Icon(
                      AppIcons.newDeck,
                      size: AppIconSize.standard,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      createBookFlow(
                        context,
                        ref,
                        parentNotebookId: widget.currentNotebookId,
                        isFolder: true,
                      );
                    },
                  ),
                  IconButton(
                    tooltip: l10n.booksNew,
                    icon: const Icon(AppIcons.add, size: AppIconSize.standard),
                    onPressed: () {
                      Navigator.of(context).pop();
                      createBookFlow(
                        context,
                        ref,
                        parentNotebookId: widget.currentNotebookId,
                      );
                    },
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            Expanded(
              child: booksAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(child: Text(l10n.booksLoadError)),
                data: (books) {
                  _ensureCurrentExpanded(books);
                  final roots = childrenOfNotebook(null, books);
                  if (roots.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(space.page),
                        child: Text(
                          l10n.booksEmpty,
                          textAlign: TextAlign.center,
                          style: context.text.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }
                  return ListView(
                    padding: EdgeInsets.symmetric(vertical: space.xs),
                    children: [
                      for (final book in roots)
                        ..._buildNode(context, book, books, 0),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildNode(
    BuildContext context,
    Notebook book,
    List<Notebook> allBooks,
    int depth,
  ) {
    final children = childrenOfNotebook(book.id, allBooks);
    final isExpanded = _expanded.contains(book.id);
    final selected =
        widget.currentPageId == null && widget.currentNotebookId == book.id;
    final tone = context.palette.byName(book.colorKey ?? defaultBookColor);
    final colors = context.colors;

    return [
      _SidebarRow(
        depth: depth,
        title: book.title,
        icon: bookIcon(book),
        iconColor: tone.strong,
        selected: selected,
        canExpand: children.isNotEmpty || !book.isFolder,
        expanded: isExpanded,
        onToggle: () => setState(() {
          if (!_expanded.remove(book.id)) _expanded.add(book.id);
        }),
        onTap: () {
          Navigator.of(context).pop();
          if (widget.currentNotebookId == book.id &&
              widget.currentPageId == null) {
            return;
          }
          context.pushReplacement(Routes.book(book.id));
        },
      ),
      if (isExpanded) ...[
        for (final child in children)
          ..._buildNode(context, child, allBooks, depth + 1),
        if (!book.isFolder)
          _SidebarPagesBranch(
            notebookId: book.id,
            depth: depth + 1,
            currentPageId: widget.currentPageId,
            iconColor: colors.onSurfaceVariant,
          ),
      ],
    ];
  }
}

class _SidebarPagesBranch extends ConsumerWidget {
  const _SidebarPagesBranch({
    required this.notebookId,
    required this.depth,
    required this.currentPageId,
    required this.iconColor,
  });

  final String notebookId;
  final int depth;
  final String? currentPageId;
  final Color iconColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = ref.watch(pagesOfNotebookProvider(notebookId)).value;
    if (pages == null || pages.isEmpty) return const SizedBox.shrink();
    final flat = flattenPages(pages);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (page, pageDepth) in flat)
          _SidebarRow(
            depth: depth + pageDepth,
            title: page.title,
            icon: AppIcons.of(
              page.iconKey,
              fallback: pageDepth == 0 ? AppIcons.page : AppIcons.subtask,
            ),
            iconColor: iconColor,
            selected: currentPageId == page.id,
            canExpand: false,
            expanded: false,
            onToggle: null,
            onTap: () {
              Navigator.of(context).pop();
              if (currentPageId == page.id) return;
              context.pushReplacement(Routes.page(page.id));
            },
          ),
      ],
    );
  }
}

class _SidebarRow extends StatelessWidget {
  const _SidebarRow({
    required this.depth,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.selected,
    required this.canExpand,
    required this.expanded,
    required this.onToggle,
    required this.onTap,
  });

  final int depth;
  final String title;
  final IconData icon;
  final Color iconColor;
  final bool selected;
  final bool canExpand;
  final bool expanded;
  final VoidCallback? onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    final indent = space.sm + (depth * 16.0).clamp(0.0, 96.0);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: space.sm, vertical: 1),
      child: Material(
        color: selected
            ? colors.secondaryContainer
            : colors.surface.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(context.radius.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: indent,
              end: space.sm,
              top: space.xs,
              bottom: space.xs,
            ),
            child: Row(
              children: [
                if (canExpand)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onToggle,
                    child: Padding(
                      padding: EdgeInsets.all(space.xs),
                      child: Icon(
                        expanded ? AppIcons.expand : AppIcons.chevronRight,
                        size: AppIconSize.meta,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  const SizedBox(width: AppIconSize.action),
                Icon(
                  icon,
                  size: AppIconSize.meta,
                  color: selected ? colors.onSecondaryContainer : iconColor,
                ),
                SizedBox(width: space.sm),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyMedium?.copyWith(
                      color: selected
                          ? colors.onSecondaryContainer
                          : colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra de caminho estilo Notion (`Estudos / Faculdade / Cálculo`) com
/// segmentos clicáveis para navegar rapidamente para cima na hierarquia.
class BookBreadcrumbBar extends StatelessWidget {
  const BookBreadcrumbBar({
    required this.ancestors,
    this.includeLastAsLink = false,
    super.key,
  });

  final List<Notebook> ancestors;

  /// Quando `true` (ex.: dentro de uma página), o último book da cadeia também
  /// é clicável para voltar para o book.
  final bool includeLastAsLink;

  @override
  Widget build(BuildContext context) {
    if (ancestors.isEmpty) return const SizedBox.shrink();
    if (!includeLastAsLink && ancestors.length <= 1) {
      return const SizedBox.shrink();
    }
    final colors = context.colors;
    final space = context.space;
    final items = includeLastAsLink
        ? ancestors
        : ancestors.sublist(0, ancestors.length - 1);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: space.page, vertical: space.xs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: space.xs),
                child: Text(
                  '/',
                  style: context.text.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            InkWell(
              borderRadius: BorderRadius.circular(context.radius.sm),
              onTap: () => context.pushReplacement(Routes.book(items[i].id)),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: space.xs,
                  vertical: 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      bookIcon(items[i]),
                      size: AppIconSize.meta,
                      color: context.palette
                          .byName(items[i].colorKey ?? defaultBookColor)
                          .strong,
                    ),
                    SizedBox(width: space.xs),
                    Text(
                      items[i].title,
                      style: context.text.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
