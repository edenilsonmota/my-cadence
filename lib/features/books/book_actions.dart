import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/repositories/books_repository.dart';
import '../../shared/file_access.dart';
import '../../shared/widgets/appearance_picker.dart';
import '../../shared/widgets/book_icon_widget.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'book_attachments.dart';
import 'book_markdown.dart';
import 'book_tree.dart';
import 'books_providers.dart';

export '../../shared/file_access.dart';

void _snack(ScaffoldMessengerState messenger, String text) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

// ─── Books ───────────────────────────────────────────────────────────────────

Future<void> createBookFlow(
  BuildContext context,
  WidgetRef ref, {
  String? parentNotebookId,
  bool openAfter = true,
}) async {
  final repo = ref.read(booksRepositoryProvider);
  final l10n = context.l10n;
  final title = await showTextInputDialog(
    context,
    title: parentNotebookId == null ? l10n.booksNew : l10n.booksNewSubBook,
    label: l10n.fieldTitle,
  );
  if (title == null) return;
  final existing = await repo.watchBooks().first;
  final siblings = childrenOfNotebook(parentNotebookId, existing);
  final id = await repo.createBook(
    title: title,
    parentNotebookId: parentNotebookId,
    sortOrder: siblings.length,
  );
  if (openAfter && context.mounted) await context.push(Routes.book(id));
}

Future<void> renameBookFlow(
  BuildContext context,
  WidgetRef ref,
  Notebook book,
) async {
  final repo = ref.read(booksRepositoryProvider);
  final title = await showTextInputDialog(
    context,
    title: context.l10n.booksRename,
    label: context.l10n.fieldTitle,
    confirmLabel: context.l10n.actionSave,
    initialValue: book.title,
  );
  if (title == null) return;
  await repo.renameNotebook(book.id, title);
}

/// Cor padrão dos books (sem cor própria).
const defaultBookColor = 'ardosia';

/// Ícone do book: o do catálogo (ou padrão de página/book).
IconData bookIcon(Notebook book) =>
    AppIcons.of(book.iconKey, fallback: AppIcons.page);

Future<void> pickBookIconFlow(
  BuildContext context,
  WidgetRef ref,
  Notebook book,
) async {
  final repo = ref.read(booksRepositoryProvider);
  final choice = await showAppearancePicker(
    context,
    colorKey: book.colorKey,
    iconKey: book.iconKey,
    inheritedColor: defaultBookColor,
    inheritedIcon: AppIcons.page,
    withEmoji: true,
  );
  if (choice == null) return;
  await repo.setNotebookAppearance(
    book.id,
    colorKey: choice.colorKey,
    iconKey: choice.iconKey,
  );
}

/// Move [book] para outra pasta/book (ou para a raiz), bloqueando ciclos.
Future<void> moveNotebookFlow(
  BuildContext context,
  WidgetRef ref,
  Notebook book,
) async {
  final repo = ref.read(booksRepositoryProvider);
  final allBooks = await repo.watchBooks().first;
  if (!context.mounted) return;
  final blocked = descendantNotebookIds(book.id, allBooks);
  final tree = flattenNotebooks(allBooks);
  final l10n = context.l10n;
  const rootSentinel = '__root__';
  final picked = await showModalBottomSheet<String>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.65,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.space.page,
                vertical: context.space.sm,
              ),
              child: Text(l10n.booksMoveTo, style: context.text.titleLarge),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ListTile(
                    leading: const Icon(AppIcons.books),
                    title: Text(l10n.booksRootLevel),
                    selected: book.parentNotebookId == null,
                    onTap: () => Navigator.of(context).pop(rootSentinel),
                  ),
                  for (final (candidate, depth) in tree)
                    if (!blocked.contains(candidate.id))
                      ListTile(
                        contentPadding: EdgeInsetsDirectional.only(
                          start: context.space.page + 20.0 * depth,
                          end: context.space.page,
                        ),
                        leading: BookIconWidget(
                          iconKey: candidate.iconKey,
                          fallback: AppIcons.page,
                          color: context.palette
                              .byName(candidate.colorKey ?? defaultBookColor)
                              .strong,
                        ),
                        title: Text(candidate.title),
                        selected: book.parentNotebookId == candidate.id,
                        onTap: () => Navigator.of(context).pop(candidate.id),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (picked == null) return;
  final newParent = picked == rootSentinel ? null : picked;
  if (newParent == book.parentNotebookId) return;
  final nextOrder = childrenOfNotebook(newParent, allBooks).length;
  await repo.moveNotebook(book.id, newParent, sortOrder: nextOrder);
}

/// Sobe (`-1`) ou desce (`+1`) o book/pasta entre os irmãos.
Future<void> moveNotebookOrder(
  WidgetRef ref,
  Notebook book,
  List<Notebook> allBooks,
  int delta,
) async {
  final siblings = siblingsOfNotebook(book, allBooks);
  final from = siblings.indexWhere((b) => b.id == book.id);
  final to = from + delta;
  if (from < 0 || to < 0 || to >= siblings.length) return;
  final moved = siblings.removeAt(from);
  siblings.insert(to, moved);
  await ref.read(booksRepositoryProvider).reorderNotebooks([
    for (final b in siblings) b.id,
  ]);
}

Future<bool> deleteBookFlow(
  BuildContext context,
  WidgetRef ref,
  Notebook book, {
  bool popAfter = false,
}) async {
  final repo = ref.read(booksRepositoryProvider);
  final allBooks = await repo.watchBooks().first;
  if (!context.mounted) return false;
  final l10n = context.l10n;
  final hasChildren = hasNotebookChildren(book.id, allBooks);
  final message = hasChildren
      ? l10n.booksDeleteTreeMessage
      : l10n.booksDeleteMessage;
  final ok = await confirmDelete(
    context,
    title: l10n.booksDeleteTitle(book.title),
    message: message,
  );
  if (!ok || !context.mounted) return false;
  if (popAfter) Navigator.of(context).pop();
  await repo.deleteNotebook(book.id);
  return true;
}

Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.actionDelete),
          ),
        ],
      ),
    ) ==
    true;

Future<Map<String, Uint8List>> _readAttachmentsForPages(
  AttachmentStore store,
  Iterable<NotePage> pages, {
  Iterable<String> extraContents = const [],
}) async {
  final names = <String>{
    for (final page in pages) ...extractAttachmentNames(page.content),
    for (final content in extraContents) ...extractAttachmentNames(content),
  };
  final out = <String, Uint8List>{};
  for (final name in names) {
    final bytes = await store.readLocal(name);
    if (bytes != null) out[name] = bytes;
  }
  return out;
}

Future<void> exportBookFlow(
  BuildContext context,
  WidgetRef ref,
  Notebook book,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(booksRepositoryProvider);
  final store = ref.read(attachmentStoreProvider);
  final allBooks = await repo.watchBooks().first;
  final hasChildren = hasNotebookChildren(book.id, allBooks);
  if (!hasChildren) {
    final pages = await repo.watchPages(book.id).first;
    final attachments = await _readAttachmentsForPages(
      store,
      pages,
      extraContents: [book.content],
    );
    final saved = await ref.read(fileSaverProvider)(
      '${safeFileName(book.title)}.zip',
      bookZip(
        pages,
        cover: (title: book.title, content: book.content),
        attachments: attachments,
      ),
    );
    if (saved) _snack(messenger, l10n.booksExported(pages.length));
    return;
  }

  final groups = <BookZipGroup>[];
  final usedPrefixes = <String>{};
  final allPages = <NotePage>[];
  final extraContents = <String>[];
  Future<void> collect(Notebook current, String prefix) async {
    if (current.content.isNotEmpty) extraContents.add(current.content);
    final pages = await repo.watchPages(current.id).first;
    allPages.addAll(pages);
    groups.add((
      prefix: prefix,
      cover: (title: current.title, content: current.content),
      pages: pages,
    ));
    for (final child in childrenOfNotebook(current.id, allBooks)) {
      final base = prefix.isEmpty
          ? safeFileName(child.title)
          : '$prefix/${safeFileName(child.title)}';
      // Sub-books irmãos com o mesmo título não podem dividir a pasta.
      var childPrefix = base;
      for (var n = 2; !usedPrefixes.add(childPrefix); n++) {
        childPrefix = '$base ($n)';
      }
      await collect(child, childPrefix);
    }
  }

  await collect(book, '');
  final attachments = await _readAttachmentsForPages(
    store,
    allPages,
    extraContents: extraContents,
  );
  final saved = await ref.read(fileSaverProvider)(
    '${safeFileName(book.title)}.zip',
    bookTreeZip(groups, attachments: attachments),
  );
  if (saved) _snack(messenger, l10n.booksExported(allPages.length));
}

// ─── Importar ────────────────────────────────────────────────────────────────

/// Cria as páginas importadas (e subpáginas) no caderno.
Future<int> _createPages(
  BooksRepository repo,
  String notebookId,
  List<ImportedPage> pages, {
  String? parentId,
  int firstOrder = 0,
}) async {
  var count = 0;
  for (final (index, page) in pages.indexed) {
    final id = await repo.createPage(
      notebookId: notebookId,
      title: page.title,
      content: page.content,
      parentPageId: parentId,
      sortOrder: firstOrder + index,
    );
    count++;
    count += await _createPages(repo, notebookId, page.children, parentId: id);
  }
  return count;
}

Future<Map<String, String>> _markdownFiles(
  List<PickedFile> files,
  AttachmentStore store,
) async {
  final out = <String, String>{};
  final assetMap = <String, String>{};
  for (final file in files) {
    final name = file.name.toLowerCase();
    if (name.endsWith('.zip')) {
      for (final entry in assetsFromZip(file.bytes).entries) {
        final dot = entry.key.lastIndexOf('.');
        final ext = dot > 0 ? entry.key.substring(dot + 1) : 'jpg';
        assetMap[entry.key] = await store.saveBytes(
          entry.value,
          extension: ext,
        );
      }
      out.addAll(markdownFilesFromZip(file.bytes));
    } else if (name.endsWith('.md') ||
        name.endsWith('.markdown') ||
        name.endsWith('.txt')) {
      out[file.name] = utf8.decode(file.bytes, allowMalformed: true);
    }
  }
  if (assetMap.isEmpty) return out;
  return {
    for (final entry in out.entries)
      entry.key: assetMap.entries.fold(
        entry.value,
        (text, pair) => text.replaceAll(pair.key, pair.value),
      ),
  };
}

String _withoutExtension(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? name : name.substring(0, dot);
}

/// Na lista de books: um zip ou vários arquivos viram um book novo; um
/// arquivo só vira um book com uma página.
Future<void> importBookFlow(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final files = await ref.read(importFilesPickerProvider)();
  if (files.isEmpty) return;
  final store = ref.read(attachmentStoreProvider);
  final markdown = await _markdownFiles(files, store);
  if (markdown.isEmpty) {
    _snack(messenger, l10n.booksNoMarkdown);
    return;
  }
  final pages = importBookPages(markdown);
  final suggested = files.length == 1
      ? _withoutExtension(files.single.name)
      : l10n.booksImportedDefault;
  if (!context.mounted) return;
  final repo = ref.read(booksRepositoryProvider);
  final title = await showTextInputDialog(
    context,
    title: l10n.booksImportAsBook,
    label: l10n.booksBookTitle,
    confirmLabel: l10n.actionImport,
    initialValue: suggested,
  );
  if (title == null) return;
  final (bookId, count) = await repo.transaction(() async {
    final bookId = await repo.createBook(title: title);
    return (bookId, await _createPages(repo, bookId, pages));
  });
  _snack(messenger, l10n.booksPagesImported(count));
  if (context.mounted) await context.push(Routes.book(bookId));
}

/// Dentro de um book: cada arquivo vira uma página (o zip mantém a árvore).
Future<void> importPagesFlow(
  BuildContext context,
  WidgetRef ref,
  String notebookId,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final files = await ref.read(importFilesPickerProvider)();
  if (files.isEmpty) return;
  final store = ref.read(attachmentStoreProvider);
  final markdown = await _markdownFiles(files, store);
  if (markdown.isEmpty) {
    _snack(messenger, l10n.booksNoMarkdown);
    return;
  }
  final repo = ref.read(booksRepositoryProvider);
  final existing = await repo.watchPages(notebookId).first;
  final roots = existing.where((p) => p.parentPageId == null).length;
  final count = await repo.transaction(
    () => _createPages(
      repo,
      notebookId,
      importBookPages(markdown),
      firstOrder: roots,
    ),
  );
  _snack(messenger, l10n.booksPagesImported(count));
}

// ─── Páginas ─────────────────────────────────────────────────────────────────

Future<void> createPageFlow(
  BuildContext context,
  WidgetRef ref, {
  required String notebookId,
  String? parentId,
}) async {
  final repo = ref.read(booksRepositoryProvider);
  final title = await showTextInputDialog(
    context,
    title: parentId == null ? context.l10n.pageNew : context.l10n.pageNewSub,
    label: context.l10n.fieldTitle,
  );
  if (title == null) return;
  final pages = await repo.watchPages(notebookId).first;
  final id = await repo.createPage(
    notebookId: notebookId,
    title: title,
    parentPageId: parentId,
    sortOrder: pages.where((p) => p.parentPageId == parentId).length,
  );
  if (context.mounted) await context.push(Routes.page(id, edit: true));
}

Future<void> renamePageFlow(
  BuildContext context,
  WidgetRef ref,
  NotePage page,
) async {
  final repo = ref.read(booksRepositoryProvider);
  final title = await showTextInputDialog(
    context,
    title: context.l10n.pageRename,
    label: context.l10n.fieldTitle,
    confirmLabel: context.l10n.actionSave,
    initialValue: page.title,
  );
  if (title == null) return;
  await repo.renamePage(page.id, title);
}

/// Sobe (`-1`) ou desce (`+1`) a página entre as irmãs.
Future<void> movePage(
  WidgetRef ref,
  NotePage page,
  List<NotePage> allPages,
  int delta,
) async {
  final siblings = siblingsOf(page, allPages);
  final from = siblings.indexWhere((p) => p.id == page.id);
  final to = from + delta;
  if (from < 0 || to < 0 || to >= siblings.length) return;
  final moved = siblings.removeAt(from);
  siblings.insert(to, moved);
  await ref.read(booksRepositoryProvider).reorderPages([
    for (final p in siblings) p.id,
  ]);
}

Future<bool> deletePageFlow(
  BuildContext context,
  WidgetRef ref,
  NotePage page, {
  bool popAfter = false,
}) async {
  final ok = await confirmDelete(
    context,
    title: context.l10n.pageDeleteTitle(page.title),
    message: context.l10n.pageDeleteMessage,
  );
  if (!ok || !context.mounted) return false;
  if (popAfter) Navigator.of(context).pop();
  await ref.read(booksRepositoryProvider).deletePage(page.id);
  return true;
}

Future<void> exportPageFlow(
  BuildContext context,
  WidgetRef ref,
  NotePage page,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final saved = await ref.read(fileSaverProvider)(
    '${safeFileName(page.title)}.md',
    Uint8List.fromList(utf8.encode(pageToMarkdown(page.title, page.content))),
  );
  if (saved) _snack(messenger, l10n.pageExported);
}
