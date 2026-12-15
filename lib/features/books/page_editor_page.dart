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
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/skeleton.dart';
import '../cards/card_form_sheet.dart';
import '../tasks/widgets/task_picker.dart';
import '../update/update_providers.dart';
import 'book_actions.dart';
import 'book_markdown.dart';
import 'book_sidebar_drawer.dart';
import 'book_tree.dart';
import 'books_providers.dart';
import 'code_block_component.dart';
import 'editor_toolbar.dart';
import 'image_block_component.dart';
import 'link_card_block_component.dart';
import 'link_preview.dart';
import 'table_block_component.dart';

/// Página de um caderno com edição fluida estilo Notion (sem troca engessada
/// entre leitura e edição). O JSON do editor é a fonte da verdade (coluna
/// `content`). Salva sozinho 800 ms depois da última mudança e ao sair.
class PageEditorPage extends ConsumerStatefulWidget {
  const PageEditorPage({
    required this.pageId,
    this.startEditing = false,
    super.key,
  });

  final String pageId;

  /// Abre com o cursor/teclado já ativos (página recém-criada).
  final bool startEditing;

  @override
  ConsumerState<PageEditorPage> createState() => _PageEditorPageState();
}

class _PageEditorPageState extends ConsumerState<PageEditorPage> {
  late final BooksRepository _repo = ref.read(booksRepositoryProvider);
  late final DebouncedSaver _saver = DebouncedSaver(_save);
  final _title = TextEditingController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  NotePage? _page;
  EditorState? _editor;
  EditorScrollController? _scroll;
  StreamSubscription<EditorTransactionValue>? _changes;
  bool _missing = false;
  bool _canUndo = false;
  bool _canRedo = false;
  bool _hasSelection = false;
  bool _suppressLinkPrompt = false;
  bool _linkPromptOpen = false;

  /// Último trecho selecionado. Ao tocar no menu, o editor perde o foco e
  /// limpa a seleção; o trecho fica guardado aqui.
  String? _lastSelectedText;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final page = await _repo.getPage(widget.pageId);
    if (!mounted) return;
    if (page == null) {
      setState(() => _missing = true);
      return;
    }
    final editor = EditorState(document: documentFromContent(page.content));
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
    _title.text = page.title;
    setState(() {
      _page = page;
      _editor = editor;
      _scroll = EditorScrollController(editorState: editor);
      _hasSelection = widget.startEditing;
    });
  }

  Future<void> _save() async {
    final editor = _editor;
    if (editor == null) return;
    final title = _title.text.trim();
    await _repo.savePageContent(
      widget.pageId,
      title: title.isEmpty ? 'Sem título' : title,
      content: contentFromDocument(editor.document),
    );
  }

  @override
  void dispose() {
    unawaited(_saver.flush());
    _changes?.cancel();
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
          tx
            ..deleteNode(liveNode)
            ..insertNode(cardPath, card);
          final isLast =
              cardPath.first >= editor.document.root.children.length - 1;
          if (isLast) {
            tx
              ..insertNode(cardPath.next, paragraphNode())
              ..afterSelection = Selection.collapsed(
                Position(path: cardPath.next),
              );
          } else {
            tx.afterSelection = Selection.collapsed(
              Position(path: cardPath.next),
            );
          }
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
      if (liveCard == null) return;
      unawaited(
        fetchPreview(match.normalizedUrl).then((fresh) async {
          if (editor.isDisposed || liveCard.parent == null) return;
          final enriched = fresh.copyWith(style: style);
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
    final book = await _repo.watchNotebook(_page!.notebookId).first;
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
    );
    if (choice == null) return;
    await _repo.setPageIcon(page.id, choice.iconKey);
    if (mounted) {
      setState(() => _page = page.copyWith(iconKey: Value(choice.iconKey)));
    }
  }

  Future<void> _linkTask() async {
    final picked = await pickTask(
      context,
      current: null,
      title: context.l10n.pageLinkTask,
    );
    final taskId = picked?.id;
    if (taskId == null) return;
    await _repo.linkPage(taskId, widget.pageId);
  }

  Future<void> _createSubpage() async {
    final page = _page;
    if (page == null) return;
    await createPageFlow(
      context,
      ref,
      notebookId: page.notebookId,
      parentId: page.id,
    );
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
      ),
      TableBlockKeys.type: CadenceTableBlockComponentBuilder(
        editorState: editor,
        bookColorKey: bookColorKey,
      ),
      LinkCardBlockKeys.type: CadenceLinkCardBlockComponentBuilder(
        editorState: editor,
        openUrl: ref.read(urlOpenerProvider),
        fetchPreview: ref.read(linkPreviewFetcherProvider),
      ),
      ImageBlockKeys.type: CadenceImageBlockComponentBuilder(
        editorState: editor,
        attachments: ref.read(attachmentStoreProvider),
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
    final page = _page;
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
    if (page == null || editor == null) {
      return Scaffold(appBar: AppBar(), body: const SkeletonPage());
    }

    final book = ref.watch(notebookProvider(page.notebookId)).value;
    final allBooks = ref.watch(booksProvider).value ?? const <Notebook>[];
    final isTaskNotebook = book?.taskId != null;
    final ancestors = isTaskNotebook
        ? const <Notebook>[]
        : ancestorsOfNotebook(page.notebookId, allBooks);
    final bookColorKey = book?.colorKey ?? defaultBookColor;
    final bookColor = context.palette.byName(bookColorKey).strong;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final showToolbar = _hasSelection || keyboardOpen;

    final header = _Header(
      pageId: widget.pageId,
      ancestors: ancestors,
      icon: page.iconKey == null
          ? null
          : AppIcons.of(page.iconKey, fallback: AppIcons.page),
      iconColor: bookColor,
      onIconTap: _pickIcon,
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
              currentNotebookId: page.notebookId,
              currentPageId: page.id,
            ),
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: isTaskNotebook
            ? null
            : Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: context.l10n.booksNavigationMenu,
                  icon: const Icon(AppIcons.menu),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                ),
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
          PopupMenuButton<String>(
            tooltip: context.l10n.pageOptions,
            onSelected: (v) => switch (v) {
              'sub' => _createSubpage(),
              'card' => _createCardFromSelection(),
              'vincular' => _linkTask(),
              'icone' => _pickIcon(),
              'exportar' => _saver.flush().then((_) async {
                final fresh = await _repo.getPage(widget.pageId);
                if (fresh != null && context.mounted) {
                  await exportPageFlow(context, ref, fresh);
                }
              }),
              'excluir' => () {
                _saver.cancel();
                return deletePageFlow(context, ref, page, popAfter: true);
              }(),
              _ => null,
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'sub', child: Text(context.l10n.pageNewSub)),
              PopupMenuItem(
                value: 'card',
                child: Text(context.l10n.pageCreateCardFromSelection),
              ),
              PopupMenuItem(
                value: 'vincular',
                child: Text(context.l10n.pageLinkTask),
              ),
              PopupMenuItem(value: 'icone', child: Text(context.l10n.pageIcon)),
              PopupMenuItem(
                value: 'exportar',
                child: Text(context.l10n.pageExportMd),
              ),
              PopupMenuItem(
                value: 'excluir',
                child: Text(context.l10n.pageDelete),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(child: appFlowy),
            if (showToolbar)
              CadenceEditorToolbar(
                editorState: editor,
                pickImage: ref.read(bookImagePickerProvider),
                attachments: ref.read(attachmentStoreProvider),
                onCreateSubpage: _createSubpage,
              ),
          ],
        ),
      ),
    );
  }
}

/// Título e tarefas vinculadas, acima do texto.
class _Header extends ConsumerWidget {
  const _Header({
    required this.pageId,
    required this.ancestors,
    required this.icon,
    required this.iconColor,
    required this.onIconTap,
    required this.title,
    required this.onTitleChanged,
  });

  final String pageId;
  final List<Notebook> ancestors;
  final IconData? icon;
  final Color iconColor;
  final VoidCallback onIconTap;
  final TextEditingController title;
  final ValueChanged<String> onTitleChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tasks =
        ref.watch(tasksOfPageProvider(pageId)).value ?? const <Task>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookBreadcrumbBar(ancestors: ancestors, includeLastAsLink: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon case final icon?)
                IconButton(
                  tooltip: context.l10n.pageIconTooltip,
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                  onPressed: onIconTap,
                  icon: Icon(icon, size: AppIconSize.feature, color: iconColor),
                ),
              TextField(
                controller: title,
                style: theme.textTheme.headlineSmall,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: context.l10n.fieldTitle,
                  border: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: onTitleChanged,
              ),
              if (tasks.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final task in tasks)
                      ActionChip(
                        avatar: const Icon(AppIcons.task, size: 18),
                        label: Text(task.title),
                        onPressed: () => context.push(Routes.task(task.id)),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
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
