import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import '../../shared/widgets/appearance_badge.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/gradient_fab.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/tab_scaffold.dart';
import '../tasks/task_providers.dart';
import 'book_actions.dart';
import 'book_tree.dart';
import 'books_format.dart';
import 'books_providers.dart';

/// Aba Books: pastas, books e sub-books em árvore expansível estilo Notion.
class BooksPage extends ConsumerStatefulWidget {
  const BooksPage({super.key});

  @override
  ConsumerState<BooksPage> createState() => _BooksPageState();
}

class _BooksPageState extends ConsumerState<BooksPage> {
  final Set<String> _collapsed = {};

  void _toggleCollapsed(String id) {
    setState(() {
      if (!_collapsed.remove(id)) _collapsed.add(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final books = ref.watch(booksProvider);
    return TabScaffold(
      title: l10n.navBooks,
      actions: [
        IconButton(
          tooltip: l10n.booksNewFolder,
          icon: const Icon(AppIcons.newDeck),
          onPressed: () => createBookFlow(context, ref, isFolder: true),
        ),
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
          final visible = visibleNotebooksInTree(
            allBooks,
            collapsedIds: _collapsed,
          );
          return ListView(
            padding: EdgeInsets.only(
              bottom:
                  context.space.xxxl * 2 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              for (final item in visible)
                _BookTile(
                  book: item.book,
                  depth: item.depth,
                  hasChildren: item.hasChildren,
                  isCollapsed: item.isCollapsed,
                  allBooks: allBooks,
                  onToggle: item.hasChildren
                      ? () => _toggleCollapsed(item.book.id)
                      : null,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BookTile extends ConsumerWidget {
  const _BookTile({
    required this.book,
    required this.depth,
    required this.hasChildren,
    required this.isCollapsed,
    required this.allBooks,
    required this.onToggle,
  });

  final Notebook book;
  final int depth;
  final bool hasChildren;
  final bool isCollapsed;
  final List<Notebook> allBooks;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = context.lang;
    final l10n = context.l10n;
    final pages = book.isFolder
        ? null
        : ref.watch(pagesOfNotebookProvider(book.id)).value;
    final childCount = childrenOfNotebook(book.id, allBooks).length;
    final today = ref.watch(todayProvider);
    final edited = [
      book.updatedAt,
      for (final p in pages ?? const <NotePage>[]) p.updatedAt,
    ].reduce((a, b) => a.isAfter(b) ? a : b);

    final String? subtitle;
    if (book.isFolder) {
      subtitle = l10n.booksItemsCount(childCount);
    } else if (pages == null) {
      subtitle = null;
    } else {
      final parts = <String>[
        if (childCount > 0) l10n.booksItemsCount(childCount),
        pagesLabel(pages.length, lang: lang),
        editedLabel(edited, today, lang: lang),
      ];
      subtitle = parts.join(' · ');
    }

    final startIndent = context.space.page + (depth * 20.0).clamp(0.0, 100.0);

    return ListTile(
      contentPadding: EdgeInsetsDirectional.only(
        start: startIndent,
        end: context.space.xs,
        top: context.space.xs,
        bottom: context.space.xs,
      ),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasChildren)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onToggle,
              child: Padding(
                padding: EdgeInsets.only(right: context.space.xs),
                child: Icon(
                  isCollapsed ? AppIcons.chevronRight : AppIcons.expand,
                  size: AppIconSize.standard,
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          AppearanceBadge(
            colorKey: book.colorKey ?? defaultBookColor,
            icon: bookIcon(book),
          ),
        ],
      ),
      title: Text(book.title, style: context.text.titleMedium),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: () => context.push(Routes.book(book.id)),
      trailing: BookItemMenu(book: book, allBooks: allBooks),
    );
  }
}

/// Menu `⋮` reutilizável de uma pasta/book (usado em `BooksPage` e `BookPage`).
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
      onSelected: (v) async {
        switch (v) {
          case 'subBook':
            await createBookFlow(context, ref, parentNotebookId: book.id);
          case 'subFolder':
            await createBookFlow(
              context,
              ref,
              parentNotebookId: book.id,
              isFolder: true,
            );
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
        PopupMenuItem(value: 'subBook', child: Text(l10n.booksNewSubBook)),
        PopupMenuItem(value: 'subFolder', child: Text(l10n.booksNewSubFolder)),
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
