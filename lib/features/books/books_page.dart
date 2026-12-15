import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import '../../shared/widgets/book_icon_widget.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/gradient_fab.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/tab_scaffold.dart';
import 'book_actions.dart';
import 'book_markdown.dart';
import 'book_tree.dart';
import 'books_providers.dart';

/// Aba Books: árvore unificada estilo Notion onde todo caderno e toda página
/// tem ícone/emoji, conteúdo próprio e subpáginas em profundidade livre.
class BooksPage extends ConsumerStatefulWidget {
  const BooksPage({super.key});

  @override
  ConsumerState<BooksPage> createState() => _BooksPageState();
}

class _BooksPageState extends ConsumerState<BooksPage> {
  final Set<String> _expanded = {};

  void _toggleExpanded(String key) {
    setState(() {
      if (!_expanded.remove(key)) _expanded.add(key);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final books = ref.watch(booksProvider);
    final allBookPages = ref.watch(allBookPagesProvider).value ?? const [];

    final pagesByBook = <String, List<NotePage>>{};
    for (final (page, book) in allBookPages) {
      (pagesByBook[book.id] ??= []).add(page);
    }

    return TabScaffold(
      title: l10n.navBooks,
      actions: [
        IconButton(
          tooltip: l10n.booksImportMarkdown,
          icon: const Icon(AppIcons.import),
          onPressed: () => importBookFlow(context, ref),
        ),
      ],
      floatingActionButton: GradientFab(
        heroTag: null, // abas vivas no IndexedStack; ver CLAUDE.md
        tooltip: l10n.booksNew,
        onPressed: () => createBookFlow(context, ref),
        child: const Icon(AppIcons.add),
      ),
      body: books.when(
        loading: () => const SkeletonList(),
        error: (_, _) =>
            EmptyState(icon: AppIcons.error, message: l10n.booksLoadError),
        data: (allBooks) {
          if (allBooks.isEmpty) {
            return EmptyState(
              icon: AppIcons.book,
              message: l10n.booksEmpty,
              action: FilledButton.tonal(
                onPressed: () => importBookFlow(context, ref),
                child: Text(l10n.booksImportMarkdown),
              ),
            );
          }
          final roots = childrenOfNotebook(null, allBooks);
          return ListView(
            padding: EdgeInsets.only(
              top: context.space.xs,
              bottom:
                  context.space.xxxl * 2 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              for (final book in roots)
                ..._buildBookBranch(context, book, allBooks, pagesByBook, 0),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildBookBranch(
    BuildContext context,
    Notebook book,
    List<Notebook> allBooks,
    Map<String, List<NotePage>> pagesByBook,
    int depth,
  ) {
    final key = 'b:${book.id}';
    final expanded = _expanded.contains(key);
    final childBooks = childrenOfNotebook(book.id, allBooks);
    final bookPages = pagesByBook[book.id] ?? const <NotePage>[];
    final rootPages = directChildPages(null, bookPages);
    final color = context.palette
        .byName(book.colorKey ?? defaultBookColor)
        .strong;

    return [
      _NotionTreeRow(
        depth: depth,
        title: book.title,
        iconKey: book.iconKey,
        fallbackIcon: AppIcons.page,
        iconColor: color,
        expanded: expanded,
        onToggle: () => _toggleExpanded(key),
        onTap: () => context.push(Routes.book(book.id)),
        menu: BookItemMenu(book: book, allBooks: allBooks),
        addTooltip: context.l10n.pageNew,
        onAddChild: () {
          setState(() => _expanded.add(key));
          createPageFlow(context, ref, notebookId: book.id);
        },
      ),
      if (expanded) ...[
        if (childBooks.isEmpty && rootPages.isEmpty)
          _NoPagesHint(depth: depth + 1)
        else ...[
          for (final childBook in childBooks)
            ..._buildBookBranch(
              context,
              childBook,
              allBooks,
              pagesByBook,
              depth + 1,
            ),
          for (final page in rootPages)
            ..._buildPageBranch(context, page, bookPages, color, depth + 1),
        ],
      ],
    ];
  }

  List<Widget> _buildPageBranch(
    BuildContext context,
    NotePage page,
    List<NotePage> bookPages,
    Color bookColor,
    int depth,
  ) {
    final key = 'p:${page.id}';
    final expanded = _expanded.contains(key);
    final children = directChildPages(page.id, bookPages);

    return [
      _NotionTreeRow(
        depth: depth,
        title: page.title,
        iconKey: page.iconKey,
        fallbackIcon: AppIcons.page,
        iconColor: bookColor,
        expanded: expanded,
        onToggle: () => _toggleExpanded(key),
        onTap: () => context.push(Routes.page(page.id)),
        menu: _PageItemMenu(page: page, allPages: bookPages),
        addTooltip: context.l10n.pageNewSub,
        onAddChild: () {
          setState(() => _expanded.add(key));
          createPageFlow(
            context,
            ref,
            notebookId: page.notebookId,
            parentId: page.id,
          );
        },
      ),
      if (expanded) ...[
        if (children.isEmpty)
          _NoPagesHint(depth: depth + 1)
        else
          for (final child in children)
            ..._buildPageBranch(
              context,
              child,
              bookPages,
              bookColor,
              depth + 1,
            ),
      ],
    ];
  }
}

class _NoPagesHint extends StatelessWidget {
  const _NoPagesHint({required this.depth});

  final int depth;

  @override
  Widget build(BuildContext context) {
    final indent = context.space.page + (depth * 18.0).clamp(0.0, 108.0) + 28.0;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: indent,
        end: context.space.page,
        top: context.space.xs,
        bottom: context.space.sm,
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

class _NotionTreeRow extends StatelessWidget {
  const _NotionTreeRow({
    required this.depth,
    required this.title,
    required this.iconKey,
    required this.fallbackIcon,
    required this.iconColor,
    required this.expanded,
    required this.onToggle,
    required this.onTap,
    required this.menu,
    required this.addTooltip,
    required this.onAddChild,
  });

  final int depth;
  final String title;
  final String? iconKey;
  final IconData fallbackIcon;
  final Color iconColor;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final Widget menu;
  final String addTooltip;
  final VoidCallback onAddChild;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final space = context.space;
    final startIndent = space.sm + (depth * 18.0).clamp(0.0, 108.0);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: startIndent,
          end: space.xs,
          top: space.xs,
          bottom: space.xs,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: expanded ? l10n.booksCollapse : l10n.booksExpand,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              icon: Icon(
                expanded ? AppIcons.expand : AppIcons.chevronRight,
                size: AppIconSize.meta,
                color: colors.onSurfaceVariant,
              ),
              onPressed: onToggle,
            ),
            BookIconWidget(
              iconKey: iconKey,
              fallback: fallbackIcon,
              size: AppIconSize.standard,
              color: iconColor,
            ),
            SizedBox(width: space.sm),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyLarge,
              ),
            ),
            menu,
            IconButton(
              tooltip: addTooltip,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
              icon: Icon(
                AppIcons.add,
                size: AppIconSize.standard,
                color: colors.onSurfaceVariant,
              ),
              onPressed: onAddChild,
            ),
          ],
        ),
      ),
    );
  }
}

/// Menu `⋮` reutilizável de um book (sem conceito de pasta separada).
class BookItemMenu extends ConsumerWidget {
  const BookItemMenu({required this.book, required this.allBooks, super.key});

  final Notebook book;
  final List<Notebook> allBooks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final siblings = siblingsOfNotebook(book, allBooks);
    final index = siblings.indexWhere((b) => b.id == book.id);
    return PopupMenuButton<String>(
      tooltip: l10n.booksOptions,
      icon: Icon(
        AppIcons.more,
        size: AppIconSize.standard,
        color: context.colors.onSurfaceVariant,
      ),
      padding: EdgeInsets.zero,
      onSelected: (v) async {
        switch (v) {
          case 'subPage':
            await createPageFlow(context, ref, notebookId: book.id);
          case 'mover':
            await moveNotebookFlow(context, ref, book);
          case 'subir':
            await moveNotebookOrder(ref, book, allBooks, -1);
          case 'descer':
            await moveNotebookOrder(ref, book, allBooks, 1);
          case 'renomear':
            await renameBookFlow(context, ref, book);
          case 'icone':
            await pickBookIconFlow(context, ref, book);
          case 'exportar':
            await exportBookFlow(context, ref, book);
          case 'excluir':
            await deleteBookFlow(context, ref, book);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'subPage', child: Text(l10n.pageNew)),
        PopupMenuItem(value: 'mover', child: Text(l10n.booksMoveTo)),
        if (index > 0)
          PopupMenuItem(value: 'subir', child: Text(l10n.actionMoveUp)),
        if (index >= 0 && index < siblings.length - 1)
          PopupMenuItem(value: 'descer', child: Text(l10n.actionMoveDown)),
        PopupMenuItem(value: 'renomear', child: Text(l10n.actionRename)),
        PopupMenuItem(value: 'icone', child: Text(l10n.fieldIconAndColor)),
        PopupMenuItem(value: 'exportar', child: Text(l10n.booksExportZip)),
        PopupMenuItem(value: 'excluir', child: Text(l10n.actionDelete)),
      ],
    );
  }
}

class _PageItemMenu extends ConsumerWidget {
  const _PageItemMenu({required this.page, required this.allPages});

  final NotePage page;
  final List<NotePage> allPages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final siblings = siblingsOf(page, allPages);
    final index = siblings.indexWhere((p) => p.id == page.id);
    return PopupMenuButton<String>(
      tooltip: l10n.pageOptions,
      icon: Icon(
        AppIcons.more,
        size: AppIconSize.standard,
        color: context.colors.onSurfaceVariant,
      ),
      padding: EdgeInsets.zero,
      onSelected: (v) async {
        switch (v) {
          case 'sub':
            await createPageFlow(
              context,
              ref,
              notebookId: page.notebookId,
              parentId: page.id,
            );
          case 'subir':
            await movePage(ref, page, allPages, -1);
          case 'descer':
            await movePage(ref, page, allPages, 1);
          case 'renomear':
            await renamePageFlow(context, ref, page);
          case 'exportar':
            await exportPageFlow(context, ref, page);
          case 'excluir':
            await deletePageFlow(context, ref, page);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'sub', child: Text(l10n.pageNewSub)),
        if (index > 0)
          PopupMenuItem(value: 'subir', child: Text(l10n.actionMoveUp)),
        if (index >= 0 && index < siblings.length - 1)
          PopupMenuItem(value: 'descer', child: Text(l10n.actionMoveDown)),
        PopupMenuItem(value: 'renomear', child: Text(l10n.actionRename)),
        PopupMenuItem(value: 'exportar', child: Text(l10n.pageExportMd)),
        PopupMenuItem(value: 'excluir', child: Text(l10n.actionDelete)),
      ],
    );
  }
}
