import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'table_block_component.dart';
import 'table_ops.dart';

/// Insere [node] depois do bloco do cursor (ou no lugar dele, se vazio),
/// em um passo isolado do histórico (Desfazer).
void insertBlockAtSelection(EditorState editorState, Node node) {
  final selection = editorState.selection;
  Path? at;
  var replaceEmpty = false;
  if (selection != null && selection.isCollapsed) {
    final path = selection.end.path;
    // Se o cursor está dentro de um bloco aninhado (ex.: célula de tabela),
    // insere o novo bloco logo após o bloco raiz correspondente.
    final rootPath = path.length > 1 ? [path.first] : path;
    final current = editorState.getNodeAtPath(rootPath);
    final delta = current?.delta;
    if (current != null && path.length == 1 && delta != null && delta.isEmpty) {
      at = rootPath;
      replaceEmpty = true;
    } else if (current != null) {
      at = rootPath.next;
    }
  }
  at ??= [editorState.document.root.children.length];

  // Isola a inserção de bloco em um passo próprio do histórico (Desfazer).
  if (editorState.undoManager.undoStack.isNonEmpty) {
    editorState.undoManager.undoStack.last.seal();
  }
  final transaction = editorState.transaction;
  if (replaceEmpty) {
    final existing = editorState.getNodeAtPath(at);
    if (existing != null) transaction.deleteNode(existing);
  }
  transaction
    ..insertNode(at, node)
    ..insertNode(at.next, paragraphNode())
    ..afterSelection = Selection.collapsed(Position(path: at.next));
  editorState.apply(transaction, skipHistoryDebounce: true);
}

Widget _icon(BuildContext context, IconData icon) =>
    Icon(icon, color: MobileToolbarTheme.of(context).iconColor);

/// Tabela com seletor de colunas, linhas e cabeçalho.
final tableMobileToolbarItem = MobileToolbarItem.action(
  itemIconBuilder: (context, _, _) => _icon(context, AppIcons.table),
  actionHandler: (context, editorState) async {
    final selection = editorState.selection;
    final choice = await showTableSizeSheet(context);
    if (choice == null) return;
    editorState.selection = selection;
    insertBlockAtSelection(
      editorState,
      createTableNode(
        cols: choice.cols,
        rows: choice.rows,
        headerRow: choice.headerRow,
      ),
    );
  },
);

/// Imagem por link (URL).
final imageMobileToolbarItem = MobileToolbarItem.action(
  itemIconBuilder: (context, _, _) => _icon(context, AppIcons.image),
  actionHandler: (context, editorState) async {
    final selection = editorState.selection;
    final url = await showTextInputDialog(
      context,
      title: context.l10n.editorImageByLink,
      label: context.l10n.editorImageUrl,
      confirmLabel: context.l10n.actionInsert,
    );
    final link = url?.trim() ?? '';
    if (!link.startsWith('http')) return;
    editorState.selection = selection;
    insertBlockAtSelection(editorState, imageNode(url: link));
  },
);
