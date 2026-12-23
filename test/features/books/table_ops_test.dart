import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/features/books/table_ops.dart';

EditorState _editorWithTable({int cols = 2, int rows = 2}) {
  final table = createTableNode(cols: cols, rows: rows);
  for (var c = 0; c < cols; c++) {
    for (var r = 0; r < rows; r++) {
      final cell = findTableCell(table, c, r)!;
      cell.children.first.updateAttributes({
        'delta': [
          {'insert': 'c${c}r$r'},
        ],
      });
    }
  }
  return EditorState(
    document: Document(root: pageNode(children: [table, paragraphNode()])),
  );
}

String _cellText(Node table, int col, int row) =>
    findTableCell(table, col, row)!.children.first.delta!.toPlainText();

void main() {
  test('createTableNode cria dimensões pedidas com cabeçalho ativo', () {
    final table = createTableNode(cols: 2, rows: 4, headerRow: true);
    expect(tableDimensions(table), (cols: 2, rows: 4));
    expect(isTableHeaderRow(table), isTrue);
    expect(isTableWide(table), isFalse);
    expect(table.children, hasLength(8));
    // Última célula deve estar em (cols-1, rows-1) para tableCommands.
    expect(table.children.last.attributes[TableCellBlockKeys.colPosition], 1);
    expect(table.children.last.attributes[TableCellBlockKeys.rowPosition], 3);
  });

  test(
    'addTableRow e removeTableRow preservam texto e são atômicos no Undo',
    () {
      final editor = _editorWithTable(cols: 2, rows: 2);
      addTableRow(editor, editor.document.root.children.first);

      var table = editor.document.root.children.first;
      expect(tableDimensions(table), (cols: 2, rows: 3));
      expect(_cellText(table, 0, 0), 'c0r0');
      expect(_cellText(table, 1, 1), 'c1r1');
      expect(_cellText(table, 0, 2), '');

      // 1 único Undo volta para 2×2.
      editor.undoManager.undo();
      table = editor.document.root.children.first;
      expect(tableDimensions(table), (cols: 2, rows: 2));
      expect(_cellText(table, 1, 1), 'c1r1');

      // Remover a linha 0 mantém a antiga linha 1 como linha 0.
      removeTableRow(editor, table, row: 0);
      table = editor.document.root.children.first;
      expect(tableDimensions(table), (cols: 2, rows: 1));
      expect(_cellText(table, 0, 0), 'c0r1');
      expect(_cellText(table, 1, 0), 'c1r1');
    },
  );

  test('mexer na tabela no meio do texto não a tira do lugar', () {
    final editor = EditorState(
      document: Document(
        root: pageNode(
          children: [
            paragraphNode(text: 'a'),
            paragraphNode(text: 'b'),
            createTableNode(cols: 2, rows: 2),
            paragraphNode(text: 'c'),
          ],
        ),
      ),
    );
    List<String> order() => [
      for (final n in editor.document.root.children)
        n.delta?.toPlainText() ?? n.type,
    ];
    for (final change in [
      addTableRow,
      addTableCol,
      removeTableRow,
      removeTableCol,
    ]) {
      change(editor, editor.document.root.children[2]);
      expect(order(), ['a', 'b', 'table', 'c']);
    }
    editor.undoManager.undo();
    expect(order(), ['a', 'b', 'table', 'c']);
  });

  test('addTableCol e removeTableCol preservam texto e respondem ao Undo', () {
    final editor = _editorWithTable(cols: 2, rows: 2);
    addTableCol(editor, editor.document.root.children.first);

    var table = editor.document.root.children.first;
    expect(tableDimensions(table), (cols: 3, rows: 2));
    expect(_cellText(table, 0, 0), 'c0r0');
    expect(_cellText(table, 2, 0), '');

    removeTableCol(editor, table, col: 0);
    table = editor.document.root.children.first;
    expect(tableDimensions(table), (cols: 2, rows: 2));
    expect(_cellText(table, 0, 0), 'c1r0');

    editor.undoManager.undo();
    table = editor.document.root.children.first;
    expect(tableDimensions(table), (cols: 3, rows: 2));
    expect(_cellText(table, 0, 0), 'c0r0');
  });

  test('deleteTable remove a tabela e 1 Undo restaura intacta', () {
    final table = createTableNode(cols: 2, rows: 2);
    final editor = EditorState(
      document: Document(root: pageNode(children: [table])),
    );

    deleteTable(editor, editor.document.root.children.first);
    expect(editor.document.root.children, hasLength(1));
    expect(editor.document.root.children.first.type, ParagraphBlockKeys.type);

    editor.undoManager.undo();
    expect(editor.document.root.children, hasLength(1));
    expect(editor.document.root.children.first.type, TableBlockKeys.type);
    expect(tableDimensions(editor.document.root.children.first), (
      cols: 2,
      rows: 2,
    ));
  });

  test('toggleTableHeader e toggleTableWide alternam atributos', () {
    final editor = _editorWithTable();
    final table = editor.document.root.children.first;
    expect(isTableHeaderRow(table), isTrue);
    expect(isTableWide(table), isFalse);

    toggleTableHeader(editor, table);
    expect(isTableHeaderRow(editor.document.root.children.first), isFalse);

    toggleTableWide(editor, editor.document.root.children.first);
    expect(isTableWide(editor.document.root.children.first), isTrue);
  });

  test('tabela exporta para Markdown GFM sem erros', () {
    final editor = _editorWithTable(cols: 2, rows: 2);
    final md = documentToMarkdown(editor.document, lineBreak: '\n');
    expect(md, contains('c0r0'));
    expect(md, contains('c1r1'));
    expect(md, contains('|'));
  });
}
