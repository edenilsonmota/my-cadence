import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../shared/widgets/text_input_dialog.dart';
import '../books/book_markdown.dart';
import '../books/book_tree.dart';
import '../books/books_providers.dart';
import '../books/link_preview.dart';
import '../cards/card_form_sheet.dart';
import '../tasks/task_draft.dart';
import '../tasks/task_providers.dart';
import 'share_payload.dart';

/// Destino escolhido para o texto compartilhado de outro app.
enum ShareTarget { task, flashcard, note }

/// Tela aberta quando outro app compartilha texto ou link com o Cadence.
/// Permite transformar rapidamente o conteúdo em tarefa, flashcard ou página
/// de um book.
class ShareReceivePage extends ConsumerStatefulWidget {
  const ShareReceivePage({required this.payload, super.key});

  final SharedTextPayload payload;

  @override
  ConsumerState<ShareReceivePage> createState() => _ShareReceivePageState();
}

class _ShareReceivePageState extends ConsumerState<ShareReceivePage> {
  ShareTarget _target = ShareTarget.task;
  late final TextEditingController _title;
  late final TextEditingController _body;
  late final TextEditingController _front;
  late final TextEditingController _back;
  String? _deckId;
  String? _notebookId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final parsed = parseSharedText(widget.payload);
    _title = TextEditingController(text: parsed.title);
    _body = TextEditingController(text: parsed.body);
    _front = TextEditingController(text: parsed.title);
    _back = TextEditingController(
      text: parsed.body.isNotEmpty ? parsed.body : widget.payload.text,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _front.dispose();
    _back.dispose();
    super.dispose();
  }

  void _swapCardSides() {
    final front = _front.text;
    _front.text = _back.text;
    _back.text = front;
    setState(() {});
  }

  Future<void> _createDeck(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final repo = ref.read(cardsRepositoryProvider);
    final name = await showTextInputDialog(
      context,
      title: l10n.reviewNewDeck,
      label: l10n.reviewNameLabel,
    );
    if (name == null) return;
    final id = await repo.createDeck(name: name);
    if (mounted) setState(() => _deckId = id);
  }

  Future<void> _createBook(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final repo = ref.read(booksRepositoryProvider);
    final name = await showTextInputDialog(
      context,
      title: l10n.booksNew,
      label: l10n.booksBookTitle,
    );
    if (name == null) return;
    final id = await repo.createBook(title: name);
    if (mounted) setState(() => _notebookId = id);
  }

  Future<void> _saveTask() async {
    final title = _title.text.trim();
    if (title.isEmpty || _saving) return;
    final l10n = context.l10n;
    final today = ref.read(todayProvider);
    final tasks = ref.read(tasksRepositoryProvider);
    setState(() => _saving = true);
    final id = await tasks.createTask(
      title: title,
      notes: _body.text.trim().isEmpty ? null : _body.text.trim(),
      dueAt: today,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.shareSavedTask)));
    context.pushReplacement(Routes.task(id));
  }

  void _openTaskForm() {
    final today = ref.read(todayProvider);
    final draft = TaskDraft(
      title: _title.text.trim(),
      notes: _body.text.trim(),
      dueDate: today,
    );
    context.pushReplacement(Routes.newTask(), extra: draft);
  }

  Future<void> _saveCard() async {
    final front = _front.text.trim();
    final back = _back.text.trim();
    if (front.isEmpty || back.isEmpty || _saving) return;
    final l10n = context.l10n;
    final now = ref.read(clockProvider)();
    final cards = ref.read(cardsRepositoryProvider);
    setState(() => _saving = true);
    await cards.createCard(front: front, back: back, now: now, deckId: _deckId);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.shareSavedCard)));
    context.pop();
  }

  Future<void> _saveNote(List<Notebook> books) async {
    final title = _title.text.trim();
    if (title.isEmpty || _saving) return;
    final l10n = context.l10n;
    final repo = ref.read(booksRepositoryProvider);
    setState(() => _saving = true);
    var notebookId = _notebookId ?? books.firstOrNull?.id;
    notebookId ??= await repo.createBook(title: l10n.shareDefaultBook);
    final body = _body.text.trim();
    final String content;
    if (body.isEmpty) {
      content = '';
    } else if (normalizeLinkUrl(body) != null) {
      final preview = await ref.read(linkPreviewFetcherProvider)(body);
      final doc = Document(
        root: pageNode(children: [linkCardNode(preview), paragraphNode()]),
      );
      content = contentFromDocument(doc);
    } else {
      content = pageFromMarkdown(body, fallbackTitle: title).content;
    }
    final pageId = await repo.createPage(
      notebookId: notebookId,
      title: title,
      content: content,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.shareSavedNote)));
    context.pushReplacement(Routes.page(pageId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final space = context.space;
    final decks = ref.watch(decksProvider).value ?? const <Deck>[];
    final allBooks = ref.watch(booksProvider).value ?? const <Notebook>[];
    final books = [
      for (final b in allBooks)
        if (!b.isFolder) b,
    ];
    final selectedNotebookId = books.any((b) => b.id == _notebookId)
        ? _notebookId
        : books.firstOrNull?.id;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.shareReceiveTitle)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          space.page,
          space.sm,
          space.page,
          space.xl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          SegmentedButton<ShareTarget>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: ShareTarget.task,
                icon: const Icon(AppIcons.task, size: AppIconSize.meta),
                label: Text(l10n.shareTargetTask),
              ),
              ButtonSegment(
                value: ShareTarget.flashcard,
                icon: const Icon(AppIcons.flashcard, size: AppIconSize.meta),
                label: Text(l10n.shareTargetCard),
              ),
              ButtonSegment(
                value: ShareTarget.note,
                icon: const Icon(AppIcons.page, size: AppIconSize.meta),
                label: Text(l10n.shareTargetNote),
              ),
            ],
            selected: {_target},
            onSelectionChanged: (s) => setState(() => _target = s.single),
          ),
          SizedBox(height: space.lg),
          if (_target == ShareTarget.task) ...[
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: l10n.fieldTitle),
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: space.md),
            TextField(
              controller: _body,
              decoration: InputDecoration(labelText: l10n.fieldNotes),
              minLines: 3,
              maxLines: 6,
            ),
            SizedBox(height: space.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : _openTaskForm,
                    child: Text(l10n.actionMoreOptions),
                  ),
                ),
                SizedBox(width: space.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving || _title.text.trim().isEmpty
                        ? null
                        : _saveTask,
                    child: Text(l10n.actionSave),
                  ),
                ),
              ],
            ),
          ] else if (_target == ShareTarget.flashcard) ...[
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: decks.any((d) => d.id == _deckId)
                        ? _deckId
                        : null,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.fieldDeck),
                    items: [
                      DropdownMenuItem<String?>(child: Text(l10n.deckNone)),
                      for (final d in decks)
                        DropdownMenuItem<String?>(
                          value: d.id,
                          child: Text(d.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => _deckId = v),
                  ),
                ),
                SizedBox(width: space.xs),
                IconButton(
                  tooltip: l10n.reviewNewDeck,
                  icon: const Icon(AppIcons.newDeck),
                  onPressed: () => _createDeck(context),
                ),
              ],
            ),
            SizedBox(height: space.md),
            TextField(
              controller: _front,
              decoration: InputDecoration(labelText: l10n.cardFront),
              minLines: 2,
              maxLines: 5,
              onChanged: (_) => setState(() {}),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _swapCardSides,
                icon: const Icon(
                  AppIcons.switchAccount,
                  size: AppIconSize.meta,
                ),
                label: Text(l10n.shareSwapSides),
              ),
            ),
            TextField(
              controller: _back,
              decoration: InputDecoration(labelText: l10n.cardBack),
              minLines: 2,
              maxLines: 5,
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: space.lg),
            FilledButton(
              onPressed:
                  _saving ||
                      _front.text.trim().isEmpty ||
                      _back.text.trim().isEmpty
                  ? null
                  : _saveCard,
              child: Text(l10n.actionSave),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: selectedNotebookId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.navBooks),
                    items: [
                      if (books.isEmpty)
                        DropdownMenuItem<String?>(
                          child: Text(l10n.shareDefaultBook),
                        ),
                      for (final b in books)
                        DropdownMenuItem<String?>(
                          value: b.id,
                          child: Text(
                            notebookPathLabel(b, allBooks),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _notebookId = v),
                  ),
                ),
                SizedBox(width: space.xs),
                IconButton(
                  tooltip: l10n.booksNew,
                  icon: const Icon(AppIcons.newPage),
                  onPressed: () => _createBook(context),
                ),
              ],
            ),
            SizedBox(height: space.md),
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: l10n.fieldTitle),
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: space.md),
            TextField(
              controller: _body,
              decoration: InputDecoration(labelText: l10n.shareNoteContent),
              minLines: 4,
              maxLines: 8,
            ),
            SizedBox(height: space.lg),
            FilledButton(
              onPressed: _saving || _title.text.trim().isEmpty
                  ? null
                  : () => _saveNote(books),
              child: Text(l10n.actionSave),
            ),
          ],
        ],
      ),
    );
  }
}
