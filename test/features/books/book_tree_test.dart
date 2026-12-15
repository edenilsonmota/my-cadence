import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/features/books/book_tree.dart';

Notebook _nb(
  String id,
  String title, {
  String? parentId,
  int sortOrder = 0,
  bool isFolder = false,
}) => Notebook(
  id: id,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  dirty: false,
  title: title,
  parentNotebookId: parentId,
  sortOrder: sortOrder,
  isFolder: isFolder,
);

void main() {
  test(
    'flattenNotebooks respeita profundidade, sortOrder e órfãos na raiz',
    () {
      final books = [
        _nb('b', 'Beta', sortOrder: 1),
        _nb('a', 'Alpha', sortOrder: 0, isFolder: true),
        _nb('a1', 'Sub 1', parentId: 'a', sortOrder: 0),
        _nb('a1x', 'Neto', parentId: 'a1', sortOrder: 0),
        _nb('orphan', 'Órfão', parentId: 'missing', sortOrder: 2),
      ];
      final flat = flattenNotebooks(books);
      expect(
        [for (final (b, d) in flat) (b.id, d)],
        [('a', 0), ('a1', 1), ('a1x', 2), ('b', 0), ('orphan', 0)],
      );
    },
  );

  test('visibleNotebooksInTree oculta descendentes de nós recolhidos', () {
    final books = [
      _nb('f', 'Faculdade', isFolder: true),
      _nb('b', 'Cálculo', parentId: 'f'),
      _nb('s', 'Integrais', parentId: 'b'),
    ];
    final expanded = visibleNotebooksInTree(books, collapsedIds: const {});
    expect([for (final v in expanded) v.book.id], ['f', 'b', 's']);

    final collapsed = visibleNotebooksInTree(books, collapsedIds: const {'f'});
    expect([for (final v in collapsed) v.book.id], ['f']);
    expect(collapsed.single.hasChildren, isTrue);
    expect(collapsed.single.isCollapsed, isTrue);
  });

  test('ancestorsOfNotebook e notebookPathLabel montam caminho com /', () {
    final books = [
      _nb('f', 'Estudos', isFolder: true),
      _nb('b', 'Faculdade', parentId: 'f', isFolder: true),
      _nb('c', 'Cálculo', parentId: 'b'),
    ];
    expect(ancestorsOfNotebook('c', books).map((b) => b.id).toList(), [
      'f',
      'b',
      'c',
    ]);
    expect(notebookPathLabel(books[2], books), 'Estudos / Faculdade / Cálculo');
  });

  test('canMoveNotebook impede mover para si mesmo ou descendente (ciclo)', () {
    final books = [
      _nb('a', 'A', isFolder: true),
      _nb('b', 'B', parentId: 'a'),
      _nb('c', 'C', parentId: 'b'),
      _nb('d', 'D'),
    ];
    expect(
      canMoveNotebook(movingId: 'a', targetParentId: null, books: books),
      isTrue,
    );
    expect(
      canMoveNotebook(movingId: 'a', targetParentId: 'd', books: books),
      isTrue,
    );
    expect(
      canMoveNotebook(movingId: 'a', targetParentId: 'a', books: books),
      isFalse,
    );
    expect(
      canMoveNotebook(movingId: 'a', targetParentId: 'b', books: books),
      isFalse,
    );
    expect(
      canMoveNotebook(movingId: 'a', targetParentId: 'c', books: books),
      isFalse,
    );
    expect(
      canMoveNotebook(movingId: 'c', targetParentId: 'a', books: books),
      isTrue,
    );
  });
}
