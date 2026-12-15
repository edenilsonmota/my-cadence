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
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/skeleton.dart';
import '../tasks/task_providers.dart';
import 'book_actions.dart';
import 'book_markdown.dart';
import 'book_sidebar_drawer.dart';
import 'book_tree.dart';
import 'books_page.dart';
import 'books_providers.dart';

/// Um book, pasta ou caderno de tarefa: breadcrumb `/`, menu lateral estilo
/// Notion, sub-books/subpastas e a árvore de páginas.
class BookPage extends ConsumerStatefulWidget {
  const BookPage({required this.notebookId, super.key});

  final String notebookId;

  @override
  ConsumerState<BookPage> createState() => _BookPageState();
}

class _BookPageState extends ConsumerState<BookPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final book = ref.watch(notebookProvider(widget.notebookId)).value;
    final allBooks = ref.watch(booksProvider).value ?? const <Notebook>[];
    final pages = ref.watch(pagesOfNotebookProvider(widget.notebookId));
    final task = book?.taskId == null
        ? null
        : ref.watch(taskProvider(book!.taskId!)).value;
    final isFolder = book?.isFolder ?? false;
    final isTaskNotebook = book?.taskId != null;
    final subBooks = isTaskNotebook
        ? const <Notebook>[]
        : childrenOfNotebook(widget.notebookId, allBooks);
    final ancestors = isTaskNotebook
        ? const <Notebook>[]
        : ancestorsOfNotebook(widget.notebookId, allBooks);

    return Scaffold(
      key: _scaffoldKey,
      drawer: isTaskNotebook
          ? null
          : BooksNavigationDrawer(currentNotebookId: widget.notebookId),
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: Row(
          children: [
            if (!isTaskNotebook)
              IconButton(
                tooltip: l10n.booksNavigationMenu,
                icon: const Icon(AppIcons.menu),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
            Expanded(
              child: Text(
                book?.title ?? l10n.bookFallbackTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (book != null)
            PopupMenuButton<String>(
              tooltip: l10n.bookOptions,
              onSelected: (v) => switch (v) {
                'subBook' => createBookFlow(
                  context,
                  ref,
                  parentNotebookId: book.id,
                ),
                'subFolder' => createBookFlow(
                  context,
                  ref,
                  parentNotebookId: book.id,
                  isFolder: true,
                ),
                'mover' => moveNotebookFlow(context, ref, book),
                'importar' => importPagesFlow(context, ref, widget.notebookId),
                'exportar' => exportBookFlow(context, ref, book),
                'renomear' => renameBookFlow(context, ref, book),
                'icone' => pickBookIconFlow(context, ref, book),
                'excluir' => deleteBookFlow(context, ref, book, popAfter: true),
                _ => null,
              },
              itemBuilder: (_) => [
                if (!isTaskNotebook) ...[
                  PopupMenuItem(
                    value: 'subBook',
                    child: Text(l10n.booksNewSubBook),
                  ),
                  PopupMenuItem(
                    value: 'subFolder',
                    child: Text(l10n.booksNewSubFolder),
                  ),
                  PopupMenuItem(value: 'mover', child: Text(l10n.booksMoveTo)),
                ],
                if (!isFolder)
                  PopupMenuItem(
                    value: 'importar',
                    child: Text(l10n.bookImportPages),
                  ),
                PopupMenuItem(
                  value: 'exportar',
                  child: Text(l10n.bookExportZip),
                ),
                PopupMenuItem(
                  value: 'renomear',
                  child: Text(l10n.actionRename),
                ),
                PopupMenuItem(
                  value: 'icone',
                  child: Text(l10n.fieldIconAndColor),
                ),
                if (!isTaskNotebook)
                  PopupMenuItem(
                    value: 'excluir',
                    child: Text(l10n.actionDelete),
                  ),
              ],
            ),
        ],
      ),
      floatingActionButton: GradientFab(
        tooltip: isFolder ? l10n.booksNewSubBook : l10n.pageNew,
        onPressed: () => isFolder
            ? createBookFlow(context, ref, parentNotebookId: widget.notebookId)
            : createPageFlow(context, ref, notebookId: widget.notebookId),
        child: const Icon(AppIcons.add),
      ),
      body: isFolder
          ? _FolderBody(
              book: book!,
              ancestors: ancestors,
              subBooks: subBooks,
              allBooks: allBooks,
            )
          : pages.when(
              loading: () => const SkeletonList(),
              error: (_, _) => EmptyState(
                icon: AppIcons.error,
                message: l10n.pagesLoadError,
              ),
              data: (pages) {
                final tree = flattenPages(pages);
                return ListView(
                  padding: const EdgeInsets.only(bottom: 88),
                  children: [
                    BookBreadcrumbBar(ancestors: ancestors),
                    if (task != null)
                      ListTile(
                        dense: true,
                        leading: const Icon(AppIcons.task),
                        title: Text(l10n.bookTaskNotebook(task.title)),
                        onTap: () => context.push(Routes.task(task.id)),
                      ),
                    if (subBooks.isNotEmpty) ...[
                      SectionHeader(l10n.booksSubBooksSection),
                      for (final child in subBooks)
                        _SubBookTile(child: child, allBooks: allBooks),
                    ],
                    if (subBooks.isNotEmpty && tree.isNotEmpty)
                      SectionHeader(l10n.booksPagesSection),
                    if (tree.isEmpty && subBooks.isEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: context.space.xxxl),
                        child: EmptyState(
                          icon: AppIcons.page,
                          message: l10n.pagesEmpty,
                          action: FilledButton.tonal(
                            onPressed: () => createPageFlow(
                              context,
                              ref,
                              notebookId: widget.notebookId,
                            ),
                            child: Text(l10n.pageCreate),
                          ),
                        ),
                      ),
                    for (final (page, depth) in tree)
                      _PageTile(
                        page: page,
                        depth: depth,
                        allPages: pages,
                        color: context.palette
                            .byName(book?.colorKey ?? defaultBookColor)
                            .strong,
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _FolderBody extends ConsumerWidget {
  const _FolderBody({
    required this.book,
    required this.ancestors,
    required this.subBooks,
    required this.allBooks,
  });

  final Notebook book;
  final List<Notebook> ancestors;
  final List<Notebook> subBooks;
  final List<Notebook> allBooks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        BookBreadcrumbBar(ancestors: ancestors),
        if (subBooks.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: context.space.xxxl),
            child: EmptyState(
              icon: AppIcons.deck,
              message: l10n.booksFolderEmpty,
              action: Wrap(
                spacing: context.space.sm,
                children: [
                  FilledButton.tonal(
                    onPressed: () =>
                        createBookFlow(context, ref, parentNotebookId: book.id),
                    child: Text(l10n.booksNewSubBook),
                  ),
                  OutlinedButton(
                    onPressed: () => createBookFlow(
                      context,
                      ref,
                      parentNotebookId: book.id,
                      isFolder: true,
                    ),
                    child: Text(l10n.booksNewSubFolder),
                  ),
                ],
              ),
            ),
          )
        else
          for (final child in subBooks)
            _SubBookTile(child: child, allBooks: allBooks),
      ],
    );
  }
}

class _SubBookTile extends StatelessWidget {
  const _SubBookTile({required this.child, required this.allBooks});

  final Notebook child;
  final List<Notebook> allBooks;

  @override
  Widget build(BuildContext context) {
    final subCount = childrenOfNotebook(child.id, allBooks).length;
    return ListTile(
      contentPadding: EdgeInsetsDirectional.only(
        start: context.space.page,
        end: context.space.xs,
      ),
      leading: AppearanceBadge(
        colorKey: child.colorKey ?? defaultBookColor,
        icon: bookIcon(child),
      ),
      title: Text(child.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: child.isFolder
          ? Text(context.l10n.booksItemsCount(subCount))
          : null,
      onTap: () => context.push(Routes.book(child.id)),
      trailing: BookItemMenu(book: child, allBooks: allBooks),
    );
  }
}

class _PageTile extends ConsumerWidget {
  const _PageTile({
    required this.page,
    required this.depth,
    required this.allPages,
    required this.color,
  });

  final NotePage page;
  final int depth;
  final List<NotePage> allPages;

  /// Cor do book (as páginas herdam).
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siblings = siblingsOf(page, allPages);
    final index = siblings.indexWhere((p) => p.id == page.id);
    return ListTile(
      contentPadding: EdgeInsetsDirectional.only(
        start: 16 + 24.0 * depth,
        end: 4,
      ),
      leading: Icon(
        AppIcons.of(
          page.iconKey,
          fallback: depth == 0 ? AppIcons.page : AppIcons.subtask,
        ),
        color: color,
      ),
      title: Text(page.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      onTap: () => context.push(Routes.page(page.id)),
      trailing: PopupMenuButton<String>(
        tooltip: context.l10n.pageOptions,
        onSelected: (v) => switch (v) {
          'sub' => createPageFlow(
            context,
            ref,
            notebookId: page.notebookId,
            parentId: page.id,
          ),
          'subir' => movePage(ref, page, allPages, -1),
          'descer' => movePage(ref, page, allPages, 1),
          'renomear' => renamePageFlow(context, ref, page),
          'exportar' => exportPageFlow(context, ref, page),
          'excluir' => deletePageFlow(context, ref, page),
          _ => null,
        },
        itemBuilder: (_) => [
          PopupMenuItem(value: 'sub', child: Text(context.l10n.pageNewSub)),
          if (index > 0)
            PopupMenuItem(
              value: 'subir',
              child: Text(context.l10n.actionMoveUp),
            ),
          if (index >= 0 && index < siblings.length - 1)
            PopupMenuItem(
              value: 'descer',
              child: Text(context.l10n.actionMoveDown),
            ),
          PopupMenuItem(
            value: 'renomear',
            child: Text(context.l10n.actionRename),
          ),
          PopupMenuItem(
            value: 'exportar',
            child: Text(context.l10n.pageExportMd),
          ),
          PopupMenuItem(
            value: 'excluir',
            child: Text(context.l10n.actionDelete),
          ),
        ],
      ),
    );
  }
}
