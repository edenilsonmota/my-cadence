import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import '../../shared/widgets/book_icon_widget.dart';
import 'book_actions.dart';
import 'book_tree.dart';
import 'books_providers.dart';

/// Menu lateral estilo Notion (aberto pelo ícone hamburger no topo) com a
/// árvore unificada de books e páginas aninhadas em profundidade livre.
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
  bool _booksInitialized = false;
  bool _pagesInitialized = false;

  void _ensureCurrentExpanded(
    List<Notebook> allBooks,
    Map<String, List<NotePage>>? pagesByBook,
  ) {
    final currentBookId = widget.currentNotebookId;
    if (!_booksInitialized) {
      if (currentBookId == null) {
        _booksInitialized = true;
      } else {
        final ancestors = ancestorsOfNotebook(currentBookId, allBooks);
        if (ancestors.isNotEmpty) {
          _booksInitialized = true;
          for (final ancestor in ancestors) {
            _expanded.add('b:${ancestor.id}');
          }
        }
      }
    }
    final currentPageId = widget.currentPageId;
    if (!_pagesInitialized && pagesByBook != null) {
      if (currentBookId == null || currentPageId == null) {
        _pagesInitialized = true;
      } else {
        final pages = pagesByBook[currentBookId] ?? const <NotePage>[];
        final chain = ancestorsOfPage(currentPageId, pages);
        if (chain.isNotEmpty) {
          _pagesInitialized = true;
          for (final ancestor in chain) {
            if (ancestor.id != currentPageId) {
              _expanded.add('p:${ancestor.id}');
            }
          }
        }
      }
    }
  }

  void _toggle(String key) {
    setState(() {
      if (!_expanded.remove(key)) _expanded.add(key);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final space = context.space;
    final booksAsync = ref.watch(booksProvider);
    final bookPagesAsync = ref.watch(allBookPagesProvider);
    final Map<String, List<NotePage>>? loadedPagesByBook =
        bookPagesAsync.hasValue
        ? () {
            final map = <String, List<NotePage>>{};
            for (final (page, book) in bookPagesAsync.value!) {
              (map[book.id] ??= []).add(page);
            }
            return map;
          }()
        : null;
    final pagesByBook = loadedPagesByBook ?? const <String, List<NotePage>>{};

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
                    tooltip: l10n.booksNew,
                    icon: const Icon(AppIcons.add, size: AppIconSize.standard),
                    onPressed: () {
                      Navigator.of(context).pop();
                      createBookFlow(context, ref);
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
                  _ensureCurrentExpanded(books, loadedPagesByBook);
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
                        ..._buildBookNodes(
                          context,
                          book,
                          books,
                          pagesByBook,
                          0,
                        ),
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

  List<Widget> _buildBookNodes(
    BuildContext context,
    Notebook book,
    List<Notebook> allBooks,
    Map<String, List<NotePage>> pagesByBook,
    int depth,
  ) {
    final key = 'b:${book.id}';
    final childBooks = childrenOfNotebook(book.id, allBooks);
    final bookPages = pagesByBook[book.id] ?? const <NotePage>[];
    final rootPages = directChildPages(null, bookPages);
    final isExpanded = _expanded.contains(key);
    final selected =
        widget.currentPageId == null && widget.currentNotebookId == book.id;
    final tone = context.palette.byName(book.colorKey ?? defaultBookColor);

    return [
      _SidebarRow(
        depth: depth,
        title: book.title,
        iconKey: book.iconKey,
        fallbackIcon: AppIcons.page,
        iconColor: tone.strong,
        selected: selected,
        expanded: isExpanded,
        onToggle: () => _toggle(key),
        onTap: () {
          Navigator.of(context).pop();
          if (selected) return;
          context.pushReplacement(Routes.book(book.id));
        },
      ),
      if (isExpanded) ...[
        if (childBooks.isEmpty && rootPages.isEmpty)
          _EmptyBranchLabel(depth: depth + 1)
        else ...[
          for (final child in childBooks)
            ..._buildBookNodes(
              context,
              child,
              allBooks,
              pagesByBook,
              depth + 1,
            ),
          for (final page in rootPages)
            ..._buildPageNodes(
              context,
              page,
              bookPages,
              tone.strong,
              depth + 1,
            ),
        ],
      ],
    ];
  }

  List<Widget> _buildPageNodes(
    BuildContext context,
    NotePage page,
    List<NotePage> bookPages,
    Color bookColor,
    int depth,
  ) {
    final key = 'p:${page.id}';
    final children = directChildPages(page.id, bookPages);
    final isExpanded = _expanded.contains(key);
    final selected = widget.currentPageId == page.id;

    return [
      _SidebarRow(
        depth: depth,
        title: page.title,
        iconKey: page.iconKey,
        fallbackIcon: AppIcons.page,
        iconColor: bookColor,
        selected: selected,
        expanded: isExpanded,
        onToggle: () => _toggle(key),
        onTap: () {
          Navigator.of(context).pop();
          if (selected) return;
          context.pushReplacement(Routes.page(page.id));
        },
      ),
      if (isExpanded) ...[
        if (children.isEmpty)
          _EmptyBranchLabel(depth: depth + 1)
        else
          for (final child in children)
            ..._buildPageNodes(context, child, bookPages, bookColor, depth + 1),
      ],
    ];
  }
}

class _EmptyBranchLabel extends StatelessWidget {
  const _EmptyBranchLabel({required this.depth});

  final int depth;

  @override
  Widget build(BuildContext context) {
    final indent = context.space.sm + (depth * 16.0).clamp(0.0, 96.0) + 28.0;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: indent,
        end: context.space.sm,
        top: context.space.xs,
        bottom: context.space.xs,
      ),
      child: Text(
        context.l10n.booksNoChildPages,
        style: context.text.bodySmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SidebarRow extends StatelessWidget {
  const _SidebarRow({
    required this.depth,
    required this.title,
    required this.iconKey,
    required this.fallbackIcon,
    required this.iconColor,
    required this.selected,
    required this.expanded,
    required this.onToggle,
    required this.onTap,
  });

  final int depth;
  final String title;
  final String? iconKey;
  final IconData fallbackIcon;
  final Color iconColor;
  final bool selected;
  final bool expanded;
  final VoidCallback onToggle;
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
                ),
                BookIconWidget(
                  iconKey: iconKey,
                  fallback: fallbackIcon,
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

/// Barra de caminho estilo Notion (`Programação / Topicos: / Estrutura de Dados`)
/// com segmentos clicáveis para navegar rapidamente na hierarquia.
class BookBreadcrumbBar extends StatelessWidget {
  const BookBreadcrumbBar({
    required this.ancestors,
    this.pageAncestors = const [],
    this.includeLastAsLink = false,
    super.key,
  });

  final List<Notebook> ancestors;

  /// Ancestrais de página (excluindo a página atual).
  final List<NotePage> pageAncestors;

  /// Quando `true` (ex.: dentro de uma página), o último book da cadeia também
  /// é clicável para voltar para o book.
  final bool includeLastAsLink;

  @override
  Widget build(BuildContext context) {
    final bookItems = includeLastAsLink
        ? ancestors
        : (ancestors.length > 1
              ? ancestors.sublist(0, ancestors.length - 1)
              : const <Notebook>[]);
    if (bookItems.isEmpty && pageAncestors.isEmpty) {
      return const SizedBox.shrink();
    }
    final colors = context.colors;
    final space = context.space;
    final lastBookColor = ancestors.isEmpty
        ? defaultBookColor
        : (ancestors.last.colorKey ?? defaultBookColor);
    final pageColor = context.palette.byName(lastBookColor).strong;

    final segments =
        <({String title, String? iconKey, Color color, VoidCallback onTap})>[
          for (final book in bookItems)
            (
              title: book.title,
              iconKey: book.iconKey,
              color: context.palette
                  .byName(book.colorKey ?? defaultBookColor)
                  .strong,
              onTap: () => context.pushReplacement(Routes.book(book.id)),
            ),
          for (final page in pageAncestors)
            (
              title: page.title,
              iconKey: page.iconKey,
              color: pageColor,
              onTap: () => context.pushReplacement(Routes.page(page.id)),
            ),
        ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: space.page, vertical: space.xs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < segments.length; i++) ...[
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
              onTap: segments[i].onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: space.xs,
                  vertical: 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BookIconWidget(
                      iconKey: segments[i].iconKey,
                      fallback: AppIcons.page,
                      size: AppIconSize.meta,
                      color: segments[i].color,
                    ),
                    SizedBox(width: space.xs),
                    Text(
                      segments[i].title,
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
