import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/database.dart';
import '../../data/providers.dart';
import 'book_attachments.dart';
import 'link_preview.dart';

/// Busca metadados de links (YouTube oEmbed / Open Graph). Testes sobrescrevem.
final linkPreviewFetcherProvider =
    Provider<Future<LinkCardData> Function(String url)>(
      (ref) => fetchLinkPreview,
    );

/// Diretório local de anexos (imagens) dos books. Testes sobrescrevem.
final attachmentsDirProvider = Provider<Future<Directory> Function()>(
  (ref) => defaultAttachmentsDir,
);

final attachmentStoreProvider = Provider<AttachmentStore>(
  (ref) => AttachmentStore(ref.watch(attachmentsDirProvider)),
);

/// Captura imagem da câmera ou galeria. Testes sobrescrevem.
final bookImagePickerProvider = Provider<BookImagePicker>(
  (ref) => pickImageWithPlugin,
);

final booksProvider = StreamProvider.autoDispose<List<Notebook>>(
  (ref) => ref.watch(booksRepositoryProvider).watchBooks(),
);

/// Todas as páginas de todos os books (para a árvore unificada estilo Notion).
final allBookPagesProvider =
    StreamProvider.autoDispose<List<(NotePage, Notebook)>>(
      (ref) => ref.watch(booksRepositoryProvider).watchBookPages(),
    );

final notebookProvider = StreamProvider.autoDispose.family<Notebook?, String>(
  (ref, id) => ref.watch(booksRepositoryProvider).watchNotebook(id),
);

final pagesOfNotebookProvider = StreamProvider.autoDispose
    .family<List<NotePage>, String>(
      (ref, notebookId) =>
          ref.watch(booksRepositoryProvider).watchPages(notebookId),
    );

final pageProvider = StreamProvider.autoDispose.family<NotePage?, String>(
  (ref, id) => ref.watch(booksRepositoryProvider).watchPage(id),
);

/// Tarefas vinculadas à página.
final tasksOfPageProvider = StreamProvider.autoDispose
    .family<List<Task>, String>(
      (ref, pageId) =>
          ref.watch(booksRepositoryProvider).watchTasksLinkedToPage(pageId),
    );

/// Tarefas vinculadas ao book.
final tasksOfNotebookProvider = StreamProvider.autoDispose
    .family<List<Task>, String>(
      (ref, notebookId) => ref
          .watch(booksRepositoryProvider)
          .watchTasksLinkedToNotebook(notebookId),
    );
