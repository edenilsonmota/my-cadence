import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'link_card_block_component.dart';
import 'link_preview.dart';
import 'table_block_component.dart';
import 'table_ops.dart';

/// Insere [node] depois do bloco do cursor (ou no lugar dele, se vazio),
/// em um passo isolado do histórico (Desfazer). Devolve o nó vivo inserido.
Node? insertBlockAtSelection(EditorState editorState, Node node) {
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
  return editorState.getNodeAtPath(at);
}

Widget _icon(BuildContext context, IconData icon) =>
    Icon(icon, color: MobileToolbarTheme.of(context).iconColor);

/// Link moderno: com texto selecionado aplica/remove `href`; sem seleção
/// permite inserir um card rico (YouTube com capa / Open Graph) ou link texto.
MobileToolbarItem buildLinkMobileToolbarItem({
  required Future<LinkCardData> Function(String url) fetchPreview,
}) => MobileToolbarItem.action(
  itemIconBuilder: (context, _, _) => _icon(context, AppIcons.link),
  actionHandler: (context, editorState) async {
    final selection = editorState.selection;
    final hasSelection = selection != null && !selection.isCollapsed;
    final existingHref = hasSelection
        ? editorState.getDeltaAttributeValueInSelection<String>(
            AppFlowyRichTextKeys.href,
            selection,
          )
        : null;
    final choice = await showInsertLinkSheet(
      context,
      initialUrl: existingHref,
      hasSelection: hasSelection,
    );
    if (choice == null) return;
    editorState.selection = selection;

    if (hasSelection) {
      await editorState.formatDelta(selection, {
        AppFlowyRichTextKeys.href: choice.remove ? null : choice.url,
      });
      return;
    }

    if (choice.asCard) {
      final liveCard = insertBlockAtSelection(
        editorState,
        linkCardNode(fallbackLinkCard(choice.url)),
      );
      if (liveCard == null) return;
      // Enriquece o card em segundo plano sem poluir o histórico de Desfazer.
      unawaited(
        fetchPreview(choice.url).then((fresh) async {
          if (editorState.isDisposed || liveCard.parent == null) return;
          final tx = editorState.transaction
            ..updateNode(liveCard, fresh.toAttributes());
          await editorState.apply(
            tx,
            options: const ApplyOptions(source: TransactionSource.none),
            withUpdateSelection: false,
          );
        }),
      );
      return;
    }

    final text = choice.label.isNotEmpty ? choice.label : choice.url;
    final current = selection == null
        ? null
        : editorState.getNodeAtPath(selection.end.path);
    if (selection != null && current != null && current.delta != null) {
      final tx = editorState.transaction
        ..insertText(
          current,
          selection.end.offset,
          text,
          attributes: {AppFlowyRichTextKeys.href: choice.url},
        )
        ..afterSelection = Selection.collapsed(
          Position(
            path: selection.end.path,
            offset: selection.end.offset + text.length,
          ),
        );
      await editorState.apply(tx, skipHistoryDebounce: true);
    } else {
      insertBlockAtSelection(
        editorState,
        paragraphNode(
          delta: Delta()
            ..insert(text, attributes: {AppFlowyRichTextKeys.href: choice.url}),
        ),
      );
    }
  },
);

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
