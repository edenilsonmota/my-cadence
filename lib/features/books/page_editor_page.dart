import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/repositories/books_repository.dart';
import '../../shared/debounced_saver.dart';
import '../../shared/widgets/appearance_picker.dart';
import '../../shared/widgets/book_icon_widget.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/text_input_dialog.dart';
import '../cards/card_form_sheet.dart';
import '../tasks/task_providers.dart';
import '../tasks/widgets/task_picker.dart';
import '../update/update_providers.dart';
import 'block_drag_reorder.dart';
import 'book_actions.dart';
import 'book_markdown.dart';
import 'book_sidebar_drawer.dart';
import 'book_tree.dart';
import 'books_page.dart';
import 'books_providers.dart';
import 'code_block_component.dart';
import 'editor_sheets.dart';
import 'editor_toolbar.dart';
import 'editor_toolbar_items.dart';
import 'image_block_component.dart';
import 'link_card_block_component.dart';
import 'link_preview.dart';
import 'subpage_block_component.dart';
import 'table_block_component.dart';

/// Editor unificado estilo Notion para tanto um **Book** quanto uma **Página**:
/// - Ícone ou emoji clicável + título editável;
/// - Lista de subpáginas clicáveis (sublinhadas) no topo;
/// - Conteúdo rico fluido logo abaixo (sem troca leitura ↔ edição);
/// - Salva automaticamente 800 ms após a última edição e ao sair.
class PageEditorPage extends ConsumerStatefulWidget {
  const PageEditorPage({
    required String this.pageId,
    this.startEditing = false,
    super.key,
  }) : notebookId = null;

  const PageEditorPage.book({
    required String this.notebookId,
    this.startEditing = false,
    super.key,
  }) : pageId = null;

  final String? pageId;
  final String? notebookId;

  /// Abre com o cursor/teclado já ativos (página recém-criada).
  final bool startEditing;

  bool get isBook => notebookId != null;

  @override
  ConsumerState<PageEditorPage> createState() => _PageEditorPageState();
}

class _PageEditorPageState extends ConsumerState<PageEditorPage> {
  late final BooksRepository _repo = ref.read(booksRepositoryProvider);
  late final DebouncedSaver _saver = DebouncedSaver(_save);
  final _title = TextEditingController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _editorStackKey = GlobalKey();

  NotePage? _page;
  Notebook? _book;
  EditorState? _editor;
  EditorScrollController? _scroll;
  BlockDragController? _dragController;
  StreamSubscription<EditorTransactionValue>? _changes;
  bool _missing = false;
  bool _canUndo = false;
  bool _canRedo = false;
  bool _hasSelection = false;
  bool _wasKeyboardOpen = false;
  bool _suppressLinkPrompt = false;
  bool _linkPromptOpen = false;
  EditorColorChoice? _lastColor;

  /// Último trecho selecionado. Ao tocar no menu, o editor perde o foco e
  /// limpa a seleção; o trecho fica guardado aqui.
  String? _lastSelectedText;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final String initialTitle;
    final String initialContent;
    if (widget.isBook) {
      final book = await _repo.getNotebook(widget.notebookId!);
      if (!mounted) return;
      if (book == null) {
        setState(() => _missing = true);
        return;
      }
      _book = book;
      initialTitle = book.title;
      initialContent = book.content;
    } else {
      final page = await _repo.getPage(widget.pageId!);
      if (!mounted) return;
      if (page == null) {
        setState(() => _missing = true);
        return;
      }
      _page = page;
      initialTitle = page.title;
      initialContent = page.content;
    }

    final editor = EditorState(document: documentFromContent(initialContent));
    _changes = editor.transactionStream.listen((value) {
      final (time, transaction, options) = value;
      if (time == TransactionTime.after && transaction.operations.isNotEmpty) {
        _saver.schedule();
        // Uma nova edição do usuário sempre encerra o ramo de refazer.
        if (options.resolvedSource == TransactionSource.userEdit) {
          editor.undoManager.redoStack.clear();
          if (!_suppressLinkPrompt && !_linkPromptOpen) {
            final match = extractPastedUrlFromTransaction(transaction);
            if (match != null) {
              final target = editor.getNodeAtPath(match.path);
              if (target != null && target.type != CadenceCodeBlockKeys.type) {
                _linkPromptOpen = true;
                Future.microtask(() => _handlePastedUrl(match));
              }
            }
          }
        }
        scheduleMicrotask(_syncHistoryState);
      }
    });
    editor.selectionNotifier.addListener(() {
      final selection = editor.selection;
      final hasSel = selection != null;
      if (hasSel != _hasSelection && mounted) {
        setState(() => _hasSelection = hasSel);
      }
      if (selection == null) return;
      _lastSelectedText = selection.isCollapsed ? null : _selectedText();
    });
    _title.text = initialTitle;
    setState(() {
      _editor = editor;
      _scroll = EditorScrollController(editorState: editor);
      _dragController = BlockDragController(editor);
      _hasSelection = widget.startEditing;
    });
  }

  Future<void> _save() async {
    final editor = _editor;
    if (editor == null) return;
    final rawTitle = _title.text.trim();
    final title = rawTitle.isEmpty ? 'Sem título' : rawTitle;
    final content = contentFromDocument(editor.document);
    if (widget.isBook) {
      await _repo.saveNotebookContent(
        widget.notebookId!,
        title: title,
        content: content,
      );
    } else {
      await _repo.savePageContent(
        widget.pageId!,
        title: title,
        content: content,
      );
    }
  }

  @override
  void dispose() {
    unawaited(_saver.flush());
    _changes?.cancel();
    _dragController?.dispose();
    _scroll?.dispose();
    _editor?.dispose();
    _title.dispose();
    super.dispose();
  }

  void _syncHistoryState() {
    final editor = _editor;
    if (!mounted || editor == null) return;
    final canUndo = editor.undoManager.undoStack.isNonEmpty;
    final canRedo = editor.undoManager.redoStack.isNonEmpty;
    if (canUndo != _canUndo || canRedo != _canRedo) {
      setState(() {
        _canUndo = canUndo;
        _canRedo = canRedo;
      });
    }
  }

  void _undo() {
    final editor = _editor;
    if (editor == null || !editor.undoManager.undoStack.isNonEmpty) return;
    editor.undoManager.undo();
    _syncHistoryState();
  }

  void _redo() {
    final editor = _editor;
    if (editor == null || !editor.undoManager.redoStack.isNonEmpty) return;
    editor.undoManager.redo();
    _syncHistoryState();
  }

  Future<void> _handlePastedUrl(PastedUrlMatch match) async {
    final editor = _editor;
    if (!mounted || editor == null || editor.isDisposed) {
      _linkPromptOpen = false;
      return;
    }
    final fetchPreview = ref.read(linkPreviewFetcherProvider);
    PastedLinkChoice? choice;
    try {
      choice = await showPastedLinkActionSheet(
        context,
        url: match.normalizedUrl,
      );
    } finally {
      _linkPromptOpen = false;
    }
    if (choice == null ||
        choice == PastedLinkChoice.keepText ||
        !mounted ||
        editor.isDisposed) {
      return;
    }
    final liveNode = editor.getNodeAtPath(match.path);
    final delta = liveNode?.delta;
    if (liveNode == null || delta == null) return;

    if (choice == PastedLinkChoice.largeCover ||
        choice == PastedLinkChoice.compactCover) {
      final style = choice == PastedLinkChoice.compactCover
          ? LinkCardStyle.compact
          : LinkCardStyle.large;
      final plain = delta.toPlainText();
      final isWholeParagraph =
          liveNode.path.length == 1 && plain.trim() == match.rawText;
      final card = linkCardNode(
        fallbackLinkCard(match.normalizedUrl, style: style),
      );
      if (editor.undoManager.undoStack.isNonEmpty) {
        editor.undoManager.undoStack.last.seal();
      }
      final Path cardPath;
      _suppressLinkPrompt = true;
      try {
        final tx = editor.transaction;
        if (isWholeParagraph) {
          cardPath = liveNode.path;
          final isLast =
              cardPath.first >= editor.document.root.children.length - 1;
          // Insere ANTES de excluir para que `transformOperation` não desloque
          // `cardPath` para o bloco anterior (o card de cima!).
          tx
            ..insertNode(cardPath, card)
            ..deleteNode(liveNode);
          if (isLast) {
            tx.insertNode(cardPath.next, paragraphNode());
          }
          tx.afterSelection = Selection.collapsed(
            Position(path: cardPath.next),
          );
        } else {
          if (match.offset + match.length <= plain.length &&
              plain.substring(match.offset, match.offset + match.length) ==
                  match.rawText) {
            tx.deleteText(liveNode, match.offset, match.length);
          }
          cardPath = [liveNode.path.first + 1];
          tx
            ..insertNode(cardPath, card)
            ..insertNode(cardPath.next, paragraphNode())
            ..afterSelection = Selection.collapsed(
              Position(path: cardPath.next),
            );
        }
        await editor.apply(tx, skipHistoryDebounce: true);
      } finally {
        _suppressLinkPrompt = false;
      }

      final liveCard = editor.getNodeAtPath(cardPath);
      if (liveCard == null || liveCard.type != LinkCardBlockKeys.type) return;
      unawaited(
        fetchPreview(match.normalizedUrl).then((fresh) async {
          if (editor.isDisposed || liveCard.parent == null) return;
          final currentStyle =
              (liveCard.attributes[LinkCardBlockKeys.style] as String?) ??
              style;
          final enriched = fresh.copyWith(style: currentStyle);
          final tx = editor.transaction
            ..updateNode(liveCard, enriched.toAttributes());
          await editor.apply(
            tx,
            options: const ApplyOptions(source: TransactionSource.none),
            withUpdateSelection: false,
          );
        }),
      );
      return;
    }

    // Menção: transforma o link em menção clicável e substitui pelo título real.
    final plain = delta.toPlainText();
    if (match.offset + match.length > plain.length ||
        plain.substring(match.offset, match.offset + match.length) !=
            match.rawText) {
      return;
    }
    _suppressLinkPrompt = true;
    try {
      await editor.formatDelta(
        Selection.single(
          path: liveNode.path,
          startOffset: match.offset,
          endOffset: match.offset + match.length,
        ),
        {AppFlowyRichTextKeys.href: match.normalizedUrl},
      );
    } finally {
      _suppressLinkPrompt = false;
    }
    unawaited(
      fetchPreview(match.normalizedUrl).then((fresh) async {
        if (editor.isDisposed || liveNode.parent == null) return;
        final currentDelta = liveNode.delta;
        if (currentDelta == null) return;
        final label = formatMentionLabel(fresh);
        if (label == match.rawText) return;
        var pos = 0;
        for (final op in currentDelta) {
          if (op is TextInsert) {
            final href = op.attributes?[AppFlowyRichTextKeys.href] as String?;
            if (href == match.normalizedUrl && op.text == match.rawText) {
              final tx = editor.transaction
                ..replaceText(
                  liveNode,
                  pos,
                  op.text.length,
                  label,
                  attributes: {AppFlowyRichTextKeys.href: match.normalizedUrl},
                );
              await editor.apply(
                tx,
                options: const ApplyOptions(source: TransactionSource.none),
                withUpdateSelection: false,
              );
              return;
            }
            pos += op.length;
          }
        }
      }),
    );
  }

  String? _selectedText() {
    final editor = _editor;
    final selection = editor?.selection;
    if (editor == null || selection == null || selection.isCollapsed) {
      return null;
    }
    final text = editor.getTextInSelection(selection).join('\n').trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _createCardFromSelection() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final text = _selectedText() ?? _lastSelectedText;
    if (text == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.pageSelectTextFirst)));
      return;
    }
    final side = await showModalBottomSheet<String>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(AppIcons.cardFront),
              title: Text(l10n.pageUseAsFront),
              onTap: () => Navigator.of(context).pop('frente'),
            ),
            ListTile(
              leading: const Icon(AppIcons.cardBack),
              title: Text(l10n.pageUseAsBack),
              onTap: () => Navigator.of(context).pop('verso'),
            ),
          ],
        ),
      ),
    );
    if (side == null || !mounted) return;
    final bookId = widget.isBook ? widget.notebookId! : _page!.notebookId;
    final book = await _repo.watchNotebook(bookId).first;
    if (!mounted) return;
    final card = await showCardForm(
      context,
      taskId: book?.taskId,
      initialFront: side == 'frente' ? text : null,
      initialBack: side == 'verso' ? text : null,
    );
    if (card == null) return;
    await ref
        .read(cardsRepositoryProvider)
        .createCard(
          front: card.front,
          back: card.back,
          now: ref.read(clockProvider)(),
          deckId: card.deckId,
          taskId: card.taskId,
          sourcePageId: widget.pageId,
        );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.pageFlashcardCreated)));
  }

  Future<void> _pickIcon() async {
    if (widget.isBook) {
      final liveBook =
          ref.read(notebookProvider(widget.notebookId!)).value ?? _book;
      if (liveBook == null) return;
      await pickBookIconFlow(context, ref, liveBook);
      return;
    }
    final page = _page;
    if (page == null) return;
    final book = ref.read(notebookProvider(page.notebookId)).value;
    final choice = await showAppearancePicker(
      context,
      colorKey: null,
      iconKey: page.iconKey,
      inheritedColor: book?.colorKey ?? defaultBookColor,
      inheritedIcon: AppIcons.page,
      withColor: false,
      withEmoji: true,
    );
    if (choice == null) return;
    await _repo.setPageIcon(page.id, choice.iconKey);
    if (mounted) {
      setState(() => _page = page.copyWith(iconKey: Value(choice.iconKey)));
    }
  }

  Future<void> _linkTask() async {
    final pageId = widget.pageId;
    if (pageId == null) return;
    final picked = await pickTask(
      context,
      current: null,
      title: context.l10n.pageLinkTask,
    );
    final taskId = picked?.id;
    if (taskId == null) return;
    await _repo.linkPage(taskId, pageId);
  }

  Future<void> _createChildPage() async {
    final editor = _editor;
    if (editor == null) return;
    final notebookId = widget.isBook ? widget.notebookId! : _page?.notebookId;
    final parentId = widget.isBook ? null : _page?.id;
    if (notebookId == null) return;
    final savedSelection = editor.selection;

    final title = await showTextInputDialog(
      context,
      title: parentId == null ? context.l10n.pageNew : context.l10n.pageNewSub,
      label: context.l10n.fieldTitle,
    );
    if (title == null || !mounted || editor.isDisposed) return;

    final pages = await _repo.watchPages(notebookId).first;
    final id = await _repo.createPage(
      notebookId: notebookId,
      title: title,
      parentPageId: parentId,
      sortOrder: pages.where((p) => p.parentPageId == parentId).length,
    );
    // Insere o bloco de subpágina exatamente na posição atual do cursor.
    editor.selection = savedSelection;
    insertBlockAtSelection(editor, subpageNode(pageId: id));
    await _save();
    if (mounted) {
      await context.push(Routes.page(id, edit: true));
    }
  }

  EditorStyle _style(BuildContext context) {
    final colors = context.colors;
    final reading = context.type.reading;
    return EditorStyle.mobile(
      padding: EdgeInsets.symmetric(horizontal: context.space.page),
      cursorColor: colors.primary,
      dragHandleColor: colors.primary,
      selectionColor: colors.primary.withValues(alpha: 0.25),
      textSpanDecorator: buildCadenceTextSpanDecorator(
        ref.read(urlOpenerProvider),
      ),
      textStyleConfiguration: TextStyleConfiguration(
        text: reading,
        lineHeight: 1.6,
        code: context.type.code.copyWith(
          backgroundColor: colors.surfaceContainerHighest,
        ),
        href: TextStyle(
          color: colors.primary,
          decoration: TextDecoration.underline,
          decorationColor: colors.primary,
        ),
      ),
    );
  }

  Map<String, BlockComponentBuilder> _blocks(
    BuildContext context,
    EditorState editor,
    String bookColorKey,
    Color bookColor,
  ) {
    final text = context.text;
    final onSurface = context.colors.onSurface;
    return {
      ...standardBlockComponentBuilderMap,
      CadenceCodeBlockKeys.type: CadenceCodeBlockComponentBuilder(
        editorState: editor,
        dragController: _dragController,
      ),
      TableBlockKeys.type: CadenceTableBlockComponentBuilder(
        editorState: editor,
        bookColorKey: bookColorKey,
        dragController: _dragController,
      ),
      LinkCardBlockKeys.type: CadenceLinkCardBlockComponentBuilder(
        editorState: editor,
        openUrl: ref.read(urlOpenerProvider),
        fetchPreview: ref.read(linkPreviewFetcherProvider),
        dragController: _dragController,
      ),
      ImageBlockKeys.type: CadenceImageBlockComponentBuilder(
        editorState: editor,
        attachments: ref.read(attachmentStoreProvider),
        dragController: _dragController,
      ),
      SubpageBlockKeys.type: CadenceSubpageBlockComponentBuilder(
        editorState: editor,
        bookColor: bookColor,
        dragController: _dragController,
      ),
      ParagraphBlockKeys.type: ParagraphBlockComponentBuilder(
        configuration: BlockComponentConfiguration(
          placeholderText: (_) => context.l10n.pageWriteHere,
        ),
      ),
      HeadingBlockKeys.type: HeadingBlockComponentBuilder(
        textStyleBuilder: (level) => switch (level) {
          1 => text.headlineMedium!,
          2 => text.titleLarge!,
          3 => text.titleMedium!,
          _ => text.titleSmall!,
        }.copyWith(color: onSurface),
      ),
      QuoteBlockKeys.type: QuoteBlockComponentBuilder(
        iconBuilder: (context, node) => Container(
          alignment: Alignment.center,
          constraints: const BoxConstraints(minWidth: 26, minHeight: 22),
          padding: EdgeInsets.only(right: context.space.sm),
          child: Container(width: 3, color: bookColor),
        ),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final editor = _editor;
    if (_missing) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: AppIcons.searchEmpty,
          message: context.l10n.pageNotFound,
        ),
      );
    }
    if (editor == null ||
        (!widget.isBook && _page == null) ||
        (widget.isBook && _book == null)) {
      return Scaffold(appBar: AppBar(), body: const SkeletonPage());
    }

    final effectiveBookId = widget.isBook
        ? widget.notebookId!
        : _page!.notebookId;
    final liveBook =
        ref.watch(notebookProvider(effectiveBookId)).value ?? _book;
    final allBooks = ref.watch(booksProvider).value ?? const <Notebook>[];
    final allPages =
        ref.watch(pagesOfNotebookProvider(effectiveBookId)).value ??
        const <NotePage>[];
    final isTaskNotebook = liveBook?.taskId != null;
    final ownerTask = liveBook?.taskId == null
        ? null
        : ref.watch(taskProvider(liveBook!.taskId!)).value;

    final bookAncestors = isTaskNotebook
        ? const <Notebook>[]
        : ancestorsOfNotebook(effectiveBookId, allBooks);
    final pageChain = widget.isBook
        ? const <NotePage>[]
        : ancestorsOfPage(_page!.id, allPages);
    final pageAncestors = pageChain.length > 1
        ? pageChain.sublist(0, pageChain.length - 1)
        : const <NotePage>[];

    final childBooks = widget.isBook && !isTaskNotebook
        ? childrenOfNotebook(effectiveBookId, allBooks)
        : const <Notebook>[];
    final embeddedIds = extractEmbeddedSubpageIds(editor.document);
    final childPages = directChildPages(
      widget.isBook ? null : _page!.id,
      allPages,
    ).where((p) => !embeddedIds.contains(p.id)).toList();

    final bookColorKey = liveBook?.colorKey ?? defaultBookColor;
    final bookColor = context.palette.byName(bookColorKey).strong;
    final currentIconKey = widget.isBook ? liveBook?.iconKey : _page?.iconKey;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    // Se o usuário recolheu o teclado pela setinha do sistema (ex.: Samsung),
    // limpa a seleção para esconder a barra junto e permitir reabrir no próximo toque.
    if (_wasKeyboardOpen && !keyboardOpen && isCurrentRoute) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final stillClosed = MediaQuery.viewInsetsOf(context).bottom == 0;
        final stillCurrent = ModalRoute.of(context)?.isCurrent ?? true;
        if (stillClosed && stillCurrent) {
          FocusManager.instance.primaryFocus?.unfocus();
          _editor?.selection = null;
        }
      });
    }
    _wasKeyboardOpen = keyboardOpen;
    final showToolbar = _hasSelection || keyboardOpen;

    final String? parentTitle;
    if (widget.isBook) {
      parentTitle = bookAncestors.length > 1
          ? bookAncestors[bookAncestors.length - 2].title
          : null;
    } else if (pageAncestors.isNotEmpty) {
      parentTitle = pageAncestors.last.title;
    } else {
      parentTitle = liveBook?.title;
    }

    final header = _Header(
      isBook: widget.isBook,
      notebookId: effectiveBookId,
      pageId: widget.pageId,
      ownerTask: ownerTask,
      bookAncestors: bookAncestors,
      pageAncestors: pageAncestors,
      childBooks: childBooks,
      allBooks: allBooks,
      childPages: childPages,
      allPages: allPages,
      iconKey: currentIconKey,
      iconColor: bookColor,
      onIconTap: _pickIcon,
      onCreateChildPage: _createChildPage,
      title: _title,
      onTitleChanged: (_) => _saver.schedule(),
    );

    final appFlowy = _ReadingWidth(
      child: MobileFloatingToolbar(
        editorState: editor,
        editorScrollController: _scroll!,
        floatingToolbarHeight: 32,
        toolbarBuilder: (context, anchor, closeToolbar) =>
            AdaptiveTextSelectionToolbar.buttonItems(
              anchors: TextSelectionToolbarAnchors(primaryAnchor: anchor),
              buttonItems: [
                ContextMenuButtonItem(
                  label: context.l10n.actionCopy,
                  onPressed: () {
                    copyCommand.execute(editor);
                    closeToolbar();
                  },
                ),
                ContextMenuButtonItem(
                  label: context.l10n.actionCut,
                  onPressed: () {
                    cutCommand.execute(editor);
                    closeToolbar();
                  },
                ),
                ContextMenuButtonItem(
                  label: context.l10n.actionPaste,
                  onPressed: () {
                    pasteCommand.execute(editor);
                    closeToolbar();
                  },
                ),
                ContextMenuButtonItem(
                  label: context.l10n.pageCreateCard,
                  onPressed: () {
                    closeToolbar();
                    _createCardFromSelection();
                  },
                ),
              ],
            ),
        child: AppFlowyEditor(
          editorState: editor,
          editorScrollController: _scroll,
          editable: true,
          autoFocus: widget.startEditing,
          characterShortcutEvents: [
            insertNewLineInCodeBlock,
            ...standardCharacterShortcutEvents,
          ],
          editorStyle: _style(context),
          blockComponentBuilders: _blocks(
            context,
            editor,
            bookColorKey,
            bookColor,
          ),
          header: header,
          footer: const SizedBox(height: 160),
        ),
      ),
    );

    return Scaffold(
      key: _scaffoldKey,
      drawer: isTaskNotebook
          ? null
          : BooksNavigationDrawer(
              currentNotebookId: effectiveBookId,
              currentPageId: widget.pageId,
            ),
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: Row(
          children: [
            if (!isTaskNotebook)
              IconButton(
                tooltip: context.l10n.booksNavigationMenu,
                icon: const Icon(AppIcons.menu),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
            if (parentTitle != null)
              Expanded(
                child: Text(
                  parentTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          if (_canUndo || _canRedo || showToolbar) ...[
            IconButton(
              tooltip: context.l10n.actionUndo,
              icon: const Icon(AppIcons.undo),
              onPressed: _canUndo ? _undo : null,
            ),
            IconButton(
              tooltip: context.l10n.actionRedo,
              icon: const Icon(AppIcons.redo),
              onPressed: _canRedo ? _redo : null,
            ),
          ],
          if (widget.isBook && liveBook != null)
            _buildBookMenu(context, liveBook, isTaskNotebook: isTaskNotebook)
          else if (_page != null)
            _buildPageMenu(context, _page!),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                key: _editorStackKey,
                children: [
                  appFlowy,
                  if (_dragController case final dragCtrl?)
                    BlockDragGuideOverlay(
                      controller: dragCtrl,
                      stackKey: _editorStackKey,
                    ),
                ],
              ),
            ),
            if (showToolbar)
              CadenceEditorToolbar(
                editorState: editor,
                pickImage: ref.read(bookImagePickerProvider),
                attachments: ref.read(attachmentStoreProvider),
                lastColor: _lastColor,
                onLastColorChanged: (c) => _lastColor = c,
                onCreateSubpage: _createChildPage,
              ),
          ],
        ),
      ),
    );
  }

  /// Grava o pendente antes de perguntar: se a exclusão for cancelada, o
  /// texto recém-digitado não se perde.
  Future<void> _confirmDelete(Future<bool> Function() delete) async {
    await _saver.flush();
    if (mounted) await delete();
  }

  Widget _buildBookMenu(
    BuildContext context,
    Notebook book, {
    required bool isTaskNotebook,
  }) {
    final l10n = context.l10n;
    return PopupMenuButton<String>(
      tooltip: l10n.bookOptions,
      onSelected: (v) => switch (v) {
        'newPage' => _createChildPage(),
        'card' => _createCardFromSelection(),
        'importar' => importPagesFlow(context, ref, book.id),
        'exportar' => _saver.flush().then((_) async {
          final fresh = await _repo.getNotebook(book.id);
          if (fresh != null && context.mounted) {
            await exportBookFlow(context, ref, fresh);
          }
        }),
        'mover' => moveNotebookFlow(context, ref, book),
        'icone' => _pickIcon(),
        'excluir' => _confirmDelete(
          () => deleteBookFlow(context, ref, book, popAfter: true),
        ),
        _ => null,
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'newPage', child: Text(l10n.pageNew)),
        PopupMenuItem(
          value: 'card',
          child: Text(l10n.pageCreateCardFromSelection),
        ),
        PopupMenuItem(value: 'importar', child: Text(l10n.bookImportPages)),
        PopupMenuItem(value: 'exportar', child: Text(l10n.bookExportZip)),
        PopupMenuItem(value: 'icone', child: Text(l10n.fieldIconAndColor)),
        if (!isTaskNotebook) ...[
          PopupMenuItem(value: 'mover', child: Text(l10n.booksMoveTo)),
          PopupMenuItem(value: 'excluir', child: Text(l10n.actionDelete)),
        ],
      ],
    );
  }

  Widget _buildPageMenu(BuildContext context, NotePage page) {
    final l10n = context.l10n;
    return PopupMenuButton<String>(
      tooltip: l10n.pageOptions,
      onSelected: (v) => switch (v) {
        'sub' => _createChildPage(),
        'card' => _createCardFromSelection(),
        'vincular' => _linkTask(),
        'icone' => _pickIcon(),
        'exportar' => _saver.flush().then((_) async {
          final fresh = await _repo.getPage(page.id);
          if (fresh != null && context.mounted) {
            await exportPageFlow(context, ref, fresh);
          }
        }),
        'excluir' => _confirmDelete(
          () => deletePageFlow(context, ref, page, popAfter: true),
        ),
        _ => null,
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'sub', child: Text(l10n.pageNewSub)),
        PopupMenuItem(
          value: 'card',
          child: Text(l10n.pageCreateCardFromSelection),
        ),
        PopupMenuItem(value: 'vincular', child: Text(l10n.pageLinkTask)),
        PopupMenuItem(value: 'icone', child: Text(l10n.pageIcon)),
        PopupMenuItem(value: 'exportar', child: Text(l10n.pageExportMd)),
        PopupMenuItem(value: 'excluir', child: Text(l10n.pageDelete)),
      ],
    );
  }
}

/// Cabeçalho unificado estilo Notion: breadcrumb `/`, ícone/emoji clicável,
/// título editável, tarefas vinculadas e subpáginas clicáveis (sublinhadas)
/// antes do corpo de texto.
class _Header extends ConsumerWidget {
  const _Header({
    required this.isBook,
    required this.notebookId,
    required this.pageId,
    required this.ownerTask,
    required this.bookAncestors,
    required this.pageAncestors,
    required this.childBooks,
    required this.allBooks,
    required this.childPages,
    required this.allPages,
    required this.iconKey,
    required this.iconColor,
    required this.onIconTap,
    required this.onCreateChildPage,
    required this.title,
    required this.onTitleChanged,
  });

  final bool isBook;
  final String notebookId;
  final String? pageId;
  final Task? ownerTask;
  final List<Notebook> bookAncestors;
  final List<NotePage> pageAncestors;
  final List<Notebook> childBooks;
  final List<Notebook> allBooks;
  final List<NotePage> childPages;
  final List<NotePage> allPages;
  final String? iconKey;
  final Color iconColor;
  final VoidCallback onIconTap;
  final VoidCallback onCreateChildPage;
  final TextEditingController title;
  final ValueChanged<String> onTitleChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final tasks = isBook
        ? (ref.watch(tasksOfNotebookProvider(notebookId)).value ??
              const <Task>[])
        : (ref.watch(tasksOfPageProvider(pageId!)).value ?? const <Task>[]);
    final hasSubItems = childBooks.isNotEmpty || childPages.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookBreadcrumbBar(
          ancestors: bookAncestors,
          pageAncestors: pageAncestors,
          includeLastAsLink: !isBook,
        ),
        if (ownerTask case final task?)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: space.page),
            child: ActionChip(
              avatar: const Icon(AppIcons.task, size: AppIconSize.meta),
              label: Text(l10n.bookTaskNotebook(task.title)),
              onPressed: () => context.push(Routes.task(task.id)),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            space.page,
            space.sm,
            space.page,
            space.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Tooltip(
                    message: l10n.pageIconTooltip,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(context.radius.sm),
                      onTap: onIconTap,
                      child: Padding(
                        padding: EdgeInsets.all(space.xs),
                        child: BookIconWidget(
                          iconKey: iconKey,
                          fallback: AppIcons.page,
                          size: AppIconSize.feature,
                          color: iconColor,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: space.sm),
                  Expanded(
                    child: TextField(
                      controller: title,
                      style: context.text.headlineSmall,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: l10n.fieldTitle,
                        border: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: onTitleChanged,
                    ),
                  ),
                ],
              ),
              if (tasks.isNotEmpty) ...[
                SizedBox(height: space.xs),
                Wrap(
                  spacing: space.sm,
                  runSpacing: space.xs,
                  children: [
                    for (final task in tasks)
                      ActionChip(
                        avatar: const Icon(
                          AppIcons.task,
                          size: AppIconSize.meta,
                        ),
                        label: Text(task.title),
                        onPressed: () => context.push(Routes.task(task.id)),
                      ),
                  ],
                ),
              ],
              if (hasSubItems) ...[
                SizedBox(height: space.sm),
                for (final childBook in childBooks)
                  _SubBookLinkRow(book: childBook, allBooks: allBooks),
                for (final childPage in childPages)
                  _SubPageLinkRow(
                    page: childPage,
                    allPages: allPages,
                    color: iconColor,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SubBookLinkRow extends StatelessWidget {
  const _SubBookLinkRow({required this.book, required this.allBooks});

  final Notebook book;
  final List<Notebook> allBooks;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    final bookColor = context.palette
        .byName(book.colorKey ?? defaultBookColor)
        .strong;
    return InkWell(
      borderRadius: BorderRadius.circular(context.radius.sm),
      onTap: () => context.push(Routes.book(book.id)),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: space.xs),
        child: Row(
          children: [
            BookIconWidget(
              iconKey: book.iconKey,
              fallback: AppIcons.page,
              size: AppIconSize.standard,
              color: bookColor,
            ),
            SizedBox(width: space.sm),
            Expanded(
              child: Text(
                book.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyLarge?.copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: colors.outline,
                ),
              ),
            ),
            BookItemMenu(book: book, allBooks: allBooks),
          ],
        ),
      ),
    );
  }
}

class _SubPageLinkRow extends ConsumerWidget {
  const _SubPageLinkRow({
    required this.page,
    required this.allPages,
    required this.color,
  });

  final NotePage page;
  final List<NotePage> allPages;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final space = context.space;
    final siblings = siblingsOf(page, allPages);
    final index = siblings.indexWhere((p) => p.id == page.id);

    return InkWell(
      borderRadius: BorderRadius.circular(context.radius.sm),
      onTap: () => context.push(Routes.page(page.id)),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: space.xs),
        child: Row(
          children: [
            BookIconWidget(
              iconKey: page.iconKey,
              fallback: AppIcons.page,
              size: AppIconSize.standard,
              color: color,
            ),
            SizedBox(width: space.sm),
            Expanded(
              child: Text(
                page.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyLarge?.copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: colors.outline,
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: l10n.pageOptions,
              icon: Icon(
                AppIcons.more,
                size: AppIconSize.standard,
                color: colors.onSurfaceVariant,
              ),
              padding: EdgeInsets.zero,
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
                PopupMenuItem(value: 'sub', child: Text(l10n.pageNewSub)),
                if (index > 0)
                  PopupMenuItem(value: 'subir', child: Text(l10n.actionMoveUp)),
                if (index >= 0 && index < siblings.length - 1)
                  PopupMenuItem(
                    value: 'descer',
                    child: Text(l10n.actionMoveDown),
                  ),
                PopupMenuItem(
                  value: 'renomear',
                  child: Text(l10n.actionRename),
                ),
                PopupMenuItem(
                  value: 'exportar',
                  child: Text(l10n.pageExportMd),
                ),
                PopupMenuItem(value: 'excluir', child: Text(l10n.actionDelete)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Centraliza o conteúdo com largura máxima de leitura.
class _ReadingWidth extends StatelessWidget {
  const _ReadingWidth({required this.child});

  static const maxWidth = 680.0;

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
