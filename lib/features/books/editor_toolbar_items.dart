import 'package:appflowy_editor/appflowy_editor.dart';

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
    if (current != null &&
        path.length == 1 &&
        current.type == ParagraphBlockKeys.type &&
        delta != null &&
        delta.isEmpty) {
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
  // Sempre insere ANTES de excluir para que `transformOperation` não desloque
  // o path da inserção para cima!
  if (replaceEmpty) {
    final existing = editorState.getNodeAtPath(at);
    transaction.insertNode(at, node);
    if (existing != null) transaction.deleteNode(existing);
    final nextPath = at.next;
    final hasNext = nextPath.first < editorState.document.root.children.length;
    if (!hasNext) {
      transaction.insertNode(nextPath, paragraphNode());
    }
    transaction.afterSelection = Selection.collapsed(Position(path: nextPath));
  } else {
    transaction
      ..insertNode(at, node)
      ..insertNode(at.next, paragraphNode())
      ..afterSelection = Selection.collapsed(Position(path: at.next));
  }
  editorState.apply(transaction, skipHistoryDebounce: true);
  return editorState.getNodeAtPath(at);
}
