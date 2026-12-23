import 'package:appflowy_editor/appflowy_editor.dart';

/// Atributos extras gravados no nó `table` pelo My Cadence.
abstract final class CadenceTableKeys {
  static const String headerRow = 'headerRow';
  static const String wide = 'wide';
}

const int kMinTableCols = 1;
const int kMaxTableCols = 8;
const int kMinTableRows = 1;
const int kMaxTableRows = 20;

/// Dimensões válidas (`cols`, `rows`) de um nó de tabela.
({int cols, int rows}) tableDimensions(Node tableNode) {
  final cols = (tableNode.attributes[TableBlockKeys.colsLen] as int?) ?? 0;
  final rows = (tableNode.attributes[TableBlockKeys.rowsLen] as int?) ?? 0;
  return (cols: cols, rows: rows);
}

bool isTableHeaderRow(Node tableNode) =>
    tableNode.attributes[CadenceTableKeys.headerRow] == true;

bool isTableWide(Node tableNode) =>
    tableNode.attributes[CadenceTableKeys.wide] == true;

/// Encontra o nó de célula `(col, row)` dentro de [tableNode].
Node? findTableCell(Node tableNode, int col, int row) {
  for (final child in tableNode.children) {
    if (child.attributes[TableCellBlockKeys.colPosition] == col &&
        child.attributes[TableCellBlockKeys.rowPosition] == row) {
      return child;
    }
  }
  return null;
}

/// Cria um nó `table` no formato padrão do AppFlowy Editor (ordem por coluna)
/// com suporte a cabeçalho destacado e largura ajustável.
Node createTableNode({
  required int cols,
  required int rows,
  bool headerRow = true,
  bool wide = false,
}) {
  final safeCols = cols.clamp(kMinTableCols, kMaxTableCols);
  final safeRows = rows.clamp(kMinTableRows, kMaxTableRows);
  final table = TableNode.fromList(
    List.generate(safeCols, (_) => List.generate(safeRows, (_) => '')),
  ).node;
  table.updateAttributes({
    CadenceTableKeys.headerRow: headerRow,
    CadenceTableKeys.wide: wide,
  });
  return table;
}

/// Célula onde o cursor está atualmente, se estiver dentro de [tableNode].
({int col, int row})? activeTableCell(EditorState editorState, Node tableNode) {
  final selection = editorState.selection;
  if (selection == null) return null;
  var current = editorState.getNodeAtPath(selection.start.path);
  while (current != null) {
    if (current.type == TableCellBlockKeys.type &&
        current.parent?.id == tableNode.id) {
      final col = current.attributes[TableCellBlockKeys.colPosition] as int?;
      final row = current.attributes[TableCellBlockKeys.rowPosition] as int?;
      if (col != null && row != null) return (col: col, row: row);
      return null;
    }
    current = current.parent;
  }
  return null;
}

Node _rebuildTable(
  Node source, {
  required int cols,
  required int rows,
  required Node Function(int col, int row) paragraphBuilder,
  bool? headerRow,
  bool? wide,
}) {
  final attrs = Map<String, Object?>.from(source.attributes)
    ..[TableBlockKeys.colsLen] = cols
    ..[TableBlockKeys.rowsLen] = rows
    ..[CadenceTableKeys.headerRow] = headerRow ?? isTableHeaderRow(source)
    ..[CadenceTableKeys.wide] = wide ?? isTableWide(source);
  final table = Node(type: TableBlockKeys.type, attributes: attrs);
  for (var col = 0; col < cols; col++) {
    for (var row = 0; row < rows; row++) {
      final cell = Node(
        type: TableCellBlockKeys.type,
        attributes: {
          TableCellBlockKeys.colPosition: col,
          TableCellBlockKeys.rowPosition: row,
        },
        children: [paragraphBuilder(col, row)],
      );
      table.insert(cell);
    }
  }
  return table;
}

Node _copyCellParagraph(Node tableNode, int col, int row) {
  final cell = findTableCell(tableNode, col, row);
  final first = cell?.children.firstOrNull;
  if (first == null) return paragraphNode();
  return first.deepCopy();
}

void _sealPreviousUndo(EditorState editorState) {
  if (editorState.undoManager.undoStack.isNonEmpty) {
    editorState.undoManager.undoStack.last.seal();
  }
}

Selection _cellSelection(Path tablePath, int col, int row, int rowsLen) {
  final cellIndex = col * rowsLen + row;
  return Selection.collapsed(Position(path: [...tablePath, cellIndex, 0]));
}

void _replaceTable(
  EditorState editorState,
  Node oldTable,
  Node newTable, {
  Selection? afterSelection,
}) {
  _sealPreviousUndo(editorState);
  final path = oldTable.path;
  // Insere ANTES de excluir: na ordem inversa, o `transformOperation` do editor
  // desloca a inserção e a tabela sobe um bloco.
  final transaction = editorState.transaction
    ..insertNode(path, newTable)
    ..deleteNode(oldTable)
    ..afterSelection = afterSelection;
  editorState.apply(transaction, skipHistoryDebounce: true);
}

/// Adiciona uma linha abaixo de [afterRow] (ou no fim) em transação única.
void addTableRow(EditorState editorState, Node tableNode, {int? afterRow}) {
  final (:cols, :rows) = tableDimensions(tableNode);
  if (cols <= 0 || rows <= 0 || rows >= kMaxTableRows) return;
  final active = activeTableCell(editorState, tableNode);
  final insertAt = ((afterRow ?? active?.row ?? (rows - 1)) + 1).clamp(0, rows);
  final newRows = rows + 1;
  final rebuilt = _rebuildTable(
    tableNode,
    cols: cols,
    rows: newRows,
    paragraphBuilder: (col, row) {
      if (row == insertAt) return paragraphNode();
      final sourceRow = row > insertAt ? row - 1 : row;
      return _copyCellParagraph(tableNode, col, sourceRow);
    },
  );
  _replaceTable(
    editorState,
    tableNode,
    rebuilt,
    afterSelection: _cellSelection(
      tableNode.path,
      active?.col ?? 0,
      insertAt,
      newRows,
    ),
  );
}

/// Remove a linha [row] (ou a linha ativa / última). Se restava apenas 1 linha,
/// exclui a tabela inteira em transação única.
void removeTableRow(EditorState editorState, Node tableNode, {int? row}) {
  final (:cols, :rows) = tableDimensions(tableNode);
  if (cols <= 0 || rows <= 0) return;
  if (rows <= 1) {
    deleteTable(editorState, tableNode);
    return;
  }
  final active = activeTableCell(editorState, tableNode);
  final removeAt = (row ?? active?.row ?? (rows - 1)).clamp(0, rows - 1);
  final newRows = rows - 1;
  final rebuilt = _rebuildTable(
    tableNode,
    cols: cols,
    rows: newRows,
    paragraphBuilder: (col, r) {
      final sourceRow = r >= removeAt ? r + 1 : r;
      return _copyCellParagraph(tableNode, col, sourceRow);
    },
  );
  final nextRow = removeAt.clamp(0, newRows - 1);
  _replaceTable(
    editorState,
    tableNode,
    rebuilt,
    afterSelection: _cellSelection(
      tableNode.path,
      active?.col ?? 0,
      nextRow,
      newRows,
    ),
  );
}

/// Adiciona uma coluna à direita de [afterCol] (ou no fim) em transação única.
void addTableCol(EditorState editorState, Node tableNode, {int? afterCol}) {
  final (:cols, :rows) = tableDimensions(tableNode);
  if (cols <= 0 || rows <= 0 || cols >= kMaxTableCols) return;
  final active = activeTableCell(editorState, tableNode);
  final insertAt = ((afterCol ?? active?.col ?? (cols - 1)) + 1).clamp(0, cols);
  final newCols = cols + 1;
  final rebuilt = _rebuildTable(
    tableNode,
    cols: newCols,
    rows: rows,
    paragraphBuilder: (col, row) {
      if (col == insertAt) return paragraphNode();
      final sourceCol = col > insertAt ? col - 1 : col;
      return _copyCellParagraph(tableNode, sourceCol, row);
    },
  );
  _replaceTable(
    editorState,
    tableNode,
    rebuilt,
    afterSelection: _cellSelection(
      tableNode.path,
      insertAt,
      active?.row ?? 0,
      rows,
    ),
  );
}

/// Remove a coluna [col] (ou a coluna ativa / última). Se restava apenas 1
/// coluna, exclui a tabela inteira em transação única.
void removeTableCol(EditorState editorState, Node tableNode, {int? col}) {
  final (:cols, :rows) = tableDimensions(tableNode);
  if (cols <= 0 || rows <= 0) return;
  if (cols <= 1) {
    deleteTable(editorState, tableNode);
    return;
  }
  final active = activeTableCell(editorState, tableNode);
  final removeAt = (col ?? active?.col ?? (cols - 1)).clamp(0, cols - 1);
  final newCols = cols - 1;
  final rebuilt = _rebuildTable(
    tableNode,
    cols: newCols,
    rows: rows,
    paragraphBuilder: (c, row) {
      final sourceCol = c >= removeAt ? c + 1 : c;
      return _copyCellParagraph(tableNode, sourceCol, row);
    },
  );
  final nextCol = removeAt.clamp(0, newCols - 1);
  _replaceTable(
    editorState,
    tableNode,
    rebuilt,
    afterSelection: _cellSelection(
      tableNode.path,
      nextCol,
      active?.row ?? 0,
      rows,
    ),
  );
}

/// Alterna o destaque da primeira linha como cabeçalho.
void toggleTableHeader(EditorState editorState, Node tableNode) {
  _sealPreviousUndo(editorState);
  final transaction = editorState.transaction
    ..updateNode(tableNode, {
      CadenceTableKeys.headerRow: !isTableHeaderRow(tableNode),
    })
    ..afterSelection = editorState.selection;
  editorState.apply(transaction, skipHistoryDebounce: true);
}

/// Alterna entre largura ajustada à tela e colunas largas com rolagem lateral.
void toggleTableWide(EditorState editorState, Node tableNode) {
  _sealPreviousUndo(editorState);
  final transaction = editorState.transaction
    ..updateNode(tableNode, {CadenceTableKeys.wide: !isTableWide(tableNode)})
    ..afterSelection = editorState.selection;
  editorState.apply(transaction, skipHistoryDebounce: true);
}

/// Exclui a tabela inteira em transação única (recuperável com Desfazer).
void deleteTable(EditorState editorState, Node tableNode) {
  _sealPreviousUndo(editorState);
  final path = tableNode.path;
  final transaction = editorState.transaction;
  final isOnlyNode = editorState.document.root.children.length <= 1;
  if (isOnlyNode) {
    transaction
      ..insertNode(path.next, paragraphNode())
      ..deleteNode(tableNode)
      ..afterSelection = Selection.collapsed(Position(path: path));
  } else {
    final targetPath = path.first > 0 ? path.previous : path;
    transaction
      ..deleteNode(tableNode)
      ..afterSelection = Selection.collapsed(Position(path: targetPath));
  }
  editorState.apply(transaction, skipHistoryDebounce: true);
}
