import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'book_attachments.dart';
import 'code_block_component.dart';
import 'editor_sheets.dart';
import 'editor_toolbar_items.dart';
import 'image_block_component.dart';
import 'image_crop_page.dart';
import 'table_block_component.dart';
import 'table_ops.dart';

/// Barra horizontal rolável acima do teclado (estilo Notion): `+` (blocos),
/// `Aa` (formatação), `Cor` (texto/fundo), imagem, desfazer/refazer, recuo,
/// mover bloco (`↑`/`↓`), excluir bloco e fechar teclado fixo à direita.
class CadenceEditorToolbar extends StatefulWidget {
  const CadenceEditorToolbar({
    required this.editorState,
    required this.pickImage,
    required this.attachments,
    this.onCreateSubpage,
    this.onPickAndInsertImage,
    super.key,
  });

  final EditorState editorState;
  final BookImagePicker pickImage;
  final AttachmentStore attachments;
  final Future<void> Function()? onCreateSubpage;

  /// Quando fornecido (Fase 4: recorte), sobrescreve a captura padrão de imagem.
  final Future<String?> Function(BuildContext rootContext)?
  onPickAndInsertImage;

  @override
  State<CadenceEditorToolbar> createState() => _CadenceEditorToolbarState();
}

class _CadenceEditorToolbarState extends State<CadenceEditorToolbar> {
  EditorColorChoice? _lastColor;

  EditorState get _editor => widget.editorState;

  Node? _currentBlock() {
    final sel = _editor.selection;
    if (sel == null) return null;
    return _editor.getNodeAtPath(sel.end.path);
  }

  Future<void> _handleBlockSheet() async {
    final selection = _editor.selection;
    final current = _currentBlock();
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    final action = await showInsertBlockSheet(
      rootContext,
      allowSubpage: widget.onCreateSubpage != null,
      currentType: current?.type,
      currentHeadingLevel: current?.attributes[HeadingBlockKeys.level] as int?,
    );
    if (action == null || _editor.isDisposed) return;
    _editor.selection = selection;

    switch (action) {
      case EditorBlockAction.subpage:
        await widget.onCreateSubpage?.call();
      case EditorBlockAction.table:
        if (!rootContext.mounted) return;
        final choice = await showTableSizeSheet(rootContext);
        if (choice == null || _editor.isDisposed) return;
        _editor.selection = selection;
        final inserted = insertBlockAtSelection(
          _editor,
          createTableNode(
            cols: choice.cols,
            rows: choice.rows,
            headerRow: choice.headerRow,
          ),
        );
        final first = inserted == null
            ? null
            : findTableCell(inserted, 0, 0)?.children.firstOrNull;
        if (first != null) {
          await _editor.updateSelectionWithReason(
            Selection.collapsed(Position(path: first.path)),
            reason: SelectionUpdateReason.transaction,
          );
        }
      case EditorBlockAction.image:
        await _handleImage(selectionOverride: selection);
      case EditorBlockAction.divider:
        insertBlockAtSelection(_editor, dividerNode());
      case EditorBlockAction.code:
        await _turnIntoOrInsert(
          codeBlockNode(),
          targetType: CadenceCodeBlockKeys.type,
        );
      case EditorBlockAction.text:
        await _turnIntoOrInsert(
          paragraphNode(),
          targetType: ParagraphBlockKeys.type,
        );
      case EditorBlockAction.heading1:
        await _turnIntoOrInsert(
          headingNode(level: 1),
          targetType: HeadingBlockKeys.type,
          extraAttributes: const {HeadingBlockKeys.level: 1},
        );
      case EditorBlockAction.heading2:
        await _turnIntoOrInsert(
          headingNode(level: 2),
          targetType: HeadingBlockKeys.type,
          extraAttributes: const {HeadingBlockKeys.level: 2},
        );
      case EditorBlockAction.heading3:
        await _turnIntoOrInsert(
          headingNode(level: 3),
          targetType: HeadingBlockKeys.type,
          extraAttributes: const {HeadingBlockKeys.level: 3},
        );
      case EditorBlockAction.bulletedList:
        await _turnIntoOrInsert(
          bulletedListNode(),
          targetType: BulletedListBlockKeys.type,
        );
      case EditorBlockAction.numberedList:
        await _turnIntoOrInsert(
          numberedListNode(),
          targetType: NumberedListBlockKeys.type,
        );
      case EditorBlockAction.todoList:
        await _turnIntoOrInsert(
          todoListNode(checked: false),
          targetType: TodoListBlockKeys.type,
          extraAttributes: const {TodoListBlockKeys.checked: false},
        );
      case EditorBlockAction.quote:
        await _turnIntoOrInsert(quoteNode(), targetType: QuoteBlockKeys.type);
    }
  }

  /// Converte o bloco atual de texto preservando o conteúdo, ou insere um novo
  /// bloco se não houver bloco de texto focado.
  Future<void> _turnIntoOrInsert(
    Node fallbackNode, {
    required String targetType,
    Map<String, Object?> extraAttributes = const {},
  }) async {
    final sel = _editor.selection;
    final node = sel == null ? null : _editor.getNodeAtPath(sel.end.path);
    if (sel == null ||
        node == null ||
        node.delta == null ||
        node.path.length > 1) {
      final inserted = insertBlockAtSelection(_editor, fallbackNode);
      if (inserted != null && inserted.delta != null) {
        await _editor.updateSelectionWithReason(
          Selection.collapsed(Position(path: inserted.path)),
          reason: SelectionUpdateReason.transaction,
        );
      }
      return;
    }
    if (_editor.undoManager.undoStack.isNonEmpty) {
      _editor.undoManager.undoStack.last.seal();
    }
    final replacement = Node(
      type: targetType,
      attributes: {
        blockComponentDelta: node.delta!.toJson(),
        if (targetType == CadenceCodeBlockKeys.type)
          CadenceCodeBlockKeys.language: 'Plain Text',
        ...extraAttributes,
      },
      children: [for (final c in node.children) c.deepCopy()],
    );
    final path = node.path;
    final tx = _editor.transaction
      ..deleteNode(node)
      ..insertNode(path, replacement)
      ..afterSelection = sel;
    await _editor.apply(tx, skipHistoryDebounce: true);
  }

  Future<void> _handleTextStyle() async {
    final selection = _editor.selection;
    if (selection == null) return;
    final active = <String>{
      for (final key in [
        AppFlowyRichTextKeys.bold,
        AppFlowyRichTextKeys.italic,
        AppFlowyRichTextKeys.underline,
        AppFlowyRichTextKeys.strikethrough,
        AppFlowyRichTextKeys.code,
      ])
        if (_editor.getDeltaAttributeValueInSelection<bool>(key, selection) ==
            true)
          key,
    };
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    final picked = await showTextStyleSheet(rootContext, activeFormats: active);
    if (picked == null || _editor.isDisposed) return;
    _editor.selection = selection;
    await _editor.toggleAttribute(picked, selection: selection);
  }

  Future<void> _handleColor() async {
    final selection = _editor.selection;
    if (selection == null) return;
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    final palette = context.palette;
    final choice = await showColorPickerSheet(
      rootContext,
      lastUsed: _lastColor,
    );
    if (choice == null || _editor.isDisposed) return;
    setState(() => _lastColor = choice);
    _editor.selection = selection;
    final hex = choice.toHex(palette);
    if (!selection.isCollapsed) {
      final key = choice.isBackground
          ? AppFlowyRichTextKeys.backgroundColor
          : AppFlowyRichTextKeys.textColor;
      await _editor.formatDelta(selection, {key: hex});
      return;
    }
    // Sem texto selecionado: fundo colore o bloco inteiro; texto colore a linha.
    final node = _editor.getNodeAtPath(selection.end.path);
    if (node == null) return;
    if (choice.isBackground) {
      final tx = _editor.transaction
        ..updateNode(node, {blockComponentBackgroundColor: hex});
      await _editor.apply(tx, skipHistoryDebounce: true);
    } else if (node.delta != null && node.delta!.isNotEmpty) {
      final full = Selection(
        start: Position(path: node.path),
        end: Position(path: node.path, offset: node.delta!.length),
      );
      await _editor.formatDelta(full, {AppFlowyRichTextKeys.textColor: hex});
    }
  }

  Future<void> _handleImage({Selection? selectionOverride}) async {
    final selection = selectionOverride ?? _editor.selection;
    final l10n = context.l10n;
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    String? imageSrc;
    if (widget.onPickAndInsertImage != null) {
      imageSrc = await widget.onPickAndInsertImage!(rootContext);
    } else {
      final choice = await showInsertImageSheet(rootContext);
      if (choice == null) return;
      switch (choice) {
        case InsertImageChoice.camera:
          final picked = await widget.pickImage(ImagePickSource.camera);
          if (picked != null && rootContext.mounted) {
            final result = await showImageCropPage(
              rootContext,
              bytes: picked.bytes,
            );
            if (result != null) {
              imageSrc = await widget.attachments.saveBytes(
                result.bytes,
                extension: result.cropped ? 'png' : picked.extension,
              );
            }
          }
        case InsertImageChoice.gallery:
          final picked = await widget.pickImage(ImagePickSource.gallery);
          if (picked != null && rootContext.mounted) {
            final result = await showImageCropPage(
              rootContext,
              bytes: picked.bytes,
            );
            if (result != null) {
              imageSrc = await widget.attachments.saveBytes(
                result.bytes,
                extension: result.cropped ? 'png' : picked.extension,
              );
            }
          }
        case InsertImageChoice.url:
          if (!rootContext.mounted) return;
          final url = await showTextInputDialog(
            rootContext,
            title: l10n.editorImageByLink,
            label: l10n.editorImageUrl,
            confirmLabel: l10n.actionInsert,
          );
          final link = url?.trim() ?? '';
          if (link.startsWith('http://') || link.startsWith('https://')) {
            imageSrc = link;
          }
      }
    }
    if (imageSrc == null || _editor.isDisposed) return;
    _editor.selection = selection;
    insertBlockAtSelection(_editor, imageNode(url: imageSrc));
  }

  Future<void> _moveBlock(int delta) async {
    final sel = _editor.selection;
    if (sel == null || sel.end.path.length != 1) return;
    final index = sel.end.path.first;
    final children = _editor.document.root.children;
    final target = index + delta;
    if (target < 0 || target >= children.length) return;
    final node = children[index];
    final copy = node.deepCopy();
    if (_editor.undoManager.undoStack.isNonEmpty) {
      _editor.undoManager.undoStack.last.seal();
    }
    final tx = _editor.transaction
      ..deleteNode(node)
      ..insertNode([target], copy)
      ..afterSelection = Selection.collapsed(
        Position(path: [target], offset: sel.end.offset),
      );
    await _editor.apply(tx, skipHistoryDebounce: true);
  }

  Future<void> _deleteCurrentBlock() async {
    final sel = _editor.selection;
    if (sel == null || sel.end.path.length != 1) return;
    final node = _editor.getNodeAtPath(sel.end.path);
    if (node == null) return;
    if (_editor.undoManager.undoStack.isNonEmpty) {
      _editor.undoManager.undoStack.last.seal();
    }
    final path = node.path;
    final tx = _editor.transaction;
    if (_editor.document.root.children.length <= 1) {
      tx
        ..insertNode(path.next, paragraphNode())
        ..deleteNode(node)
        ..afterSelection = Selection.collapsed(Position(path: path));
    } else {
      final target = path.first > 0 ? path.previous : path;
      tx
        ..deleteNode(node)
        ..afterSelection = Selection.collapsed(Position(path: target));
    }
    await _editor.apply(tx, skipHistoryDebounce: true);
  }

  void _hideKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
    _editor.selection = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final space = context.space;
    return Material(
      color: colors.surfaceContainer,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: Row(
          children: [
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: space.xs),
                children: [
                  _BarButton(
                    tooltip: l10n.editorBlocksTitle,
                    icon: AppIcons.add,
                    onPressed: _handleBlockSheet,
                  ),
                  _BarLabelButton(
                    tooltip: l10n.editorFormatTitle,
                    label: 'Aa',
                    onPressed: _handleTextStyle,
                  ),
                  _BarButton(
                    tooltip: l10n.editorColorTitle,
                    icon: AppIcons.color,
                    onPressed: _handleColor,
                  ),
                  _BarButton(
                    tooltip: l10n.editorBlockImage,
                    icon: AppIcons.image,
                    onPressed: () => unawaited(_handleImage()),
                  ),
                  _BarButton(
                    tooltip: l10n.editorIndent,
                    icon: AppIcons.indent,
                    onPressed: () => indentCommand.execute(_editor),
                  ),
                  _BarButton(
                    tooltip: l10n.editorOutdent,
                    icon: AppIcons.outdent,
                    onPressed: () => outdentCommand.execute(_editor),
                  ),
                  _BarButton(
                    tooltip: l10n.editorMoveBlockUp,
                    icon: AppIcons.arrowUp,
                    onPressed: () => unawaited(_moveBlock(-1)),
                  ),
                  _BarButton(
                    tooltip: l10n.editorMoveBlockDown,
                    icon: AppIcons.arrowDown,
                    onPressed: () => unawaited(_moveBlock(1)),
                  ),
                  _BarButton(
                    tooltip: l10n.editorDeleteBlock,
                    icon: AppIcons.delete,
                    onPressed: () => unawaited(_deleteCurrentBlock()),
                  ),
                ],
              ),
            ),
            VerticalDivider(
              width: 1,
              indent: space.sm,
              endIndent: space.sm,
              color: colors.outlineVariant,
            ),
            _BarButton(
              tooltip: l10n.editorHideKeyboard,
              icon: AppIcons.keyboardHide,
              onPressed: _hideKeyboard,
            ),
          ],
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    icon: Icon(icon, size: AppIconSize.standard),
    onPressed: onPressed,
  );
}

class _BarLabelButton extends StatelessWidget {
  const _BarLabelButton({
    required this.tooltip,
    required this.label,
    required this.onPressed,
  });

  final String tooltip;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: InkWell(
      borderRadius: BorderRadius.circular(context.radius.sm),
      onTap: onPressed,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.space.sm + 2,
          vertical: context.space.sm,
        ),
        child: Center(child: Text(label, style: context.text.titleSmall)),
      ),
    ),
  );
}
