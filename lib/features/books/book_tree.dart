/// Lógica pura de árvore para pastas, books e sub-books (estilo Notion).
library;

import '../../data/db/database.dart';

int _compareNotebooks(Notebook a, Notebook b) {
  final byOrder = a.sortOrder.compareTo(b.sortOrder);
  if (byOrder != 0) return byOrder;
  final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
  if (byTitle != 0) return byTitle;
  return a.id.compareTo(b.id);
}

/// Filhos diretos de [parentId] (`null` = raiz), ordenados por `sortOrder` e título.
List<Notebook> childrenOfNotebook(String? parentId, Iterable<Notebook> books) {
  final ids = {for (final b in books) b.id};
  return [
    for (final book in books)
      if ((ids.contains(book.parentNotebookId)
              ? book.parentNotebookId
              : null) ==
          parentId)
        book,
  ]..sort(_compareNotebooks);
}

/// Irmãos de [book] (mesmo pai), ordenados.
List<Notebook> siblingsOfNotebook(Notebook book, Iterable<Notebook> books) {
  final ids = {for (final b in books) b.id};
  final parent = ids.contains(book.parentNotebookId)
      ? book.parentNotebookId
      : null;
  return childrenOfNotebook(parent, books);
}

/// Verdadeiro se [notebookId] possui pelo menos um sub-book ou subpasta.
bool hasNotebookChildren(String notebookId, Iterable<Notebook> books) =>
    books.any((b) => b.parentNotebookId == notebookId);

/// Todos os books/pastas em ordem de leitura da árvore, com a profundidade.
/// Itens com pai ausente viram raiz; protegido contra ciclos.
List<(Notebook, int)> flattenNotebooks(Iterable<Notebook> books) {
  final ids = {for (final b in books) b.id};
  final byParent = <String?, List<Notebook>>{};
  for (final book in books) {
    final parent = ids.contains(book.parentNotebookId)
        ? book.parentNotebookId
        : null;
    (byParent[parent] ??= []).add(book);
  }
  for (final list in byParent.values) {
    list.sort(_compareNotebooks);
  }
  final out = <(Notebook, int)>[];
  final visited = <String>{};
  void visit(String? parent, int depth) {
    for (final book in byParent[parent] ?? const <Notebook>[]) {
      if (!visited.add(book.id)) continue;
      out.add((book, depth));
      visit(book.id, depth + 1);
    }
  }

  visit(null, 0);
  // Segurança extra: se algum ciclo isolado sobrou fora da raiz, lista no fim.
  for (final book in books) {
    if (visited.add(book.id)) {
      out.add((book, 0));
    }
  }
  return out;
}

/// Item visível da árvore expansível (aba Books e menu lateral).
typedef VisibleNotebookNode = ({
  Notebook book,
  int depth,
  bool hasChildren,
  bool isCollapsed,
});

/// Lista visível respeitando os nós recolhidos em [collapsedIds].
List<VisibleNotebookNode> visibleNotebooksInTree(
  Iterable<Notebook> books, {
  required Set<String> collapsedIds,
}) {
  final ids = {for (final b in books) b.id};
  final byParent = <String?, List<Notebook>>{};
  for (final book in books) {
    final parent = ids.contains(book.parentNotebookId)
        ? book.parentNotebookId
        : null;
    (byParent[parent] ??= []).add(book);
  }
  for (final list in byParent.values) {
    list.sort(_compareNotebooks);
  }
  final out = <VisibleNotebookNode>[];
  final visited = <String>{};
  void visit(String? parent, int depth) {
    for (final book in byParent[parent] ?? const <Notebook>[]) {
      if (!visited.add(book.id)) continue;
      final children = byParent[book.id] ?? const <Notebook>[];
      final hasChildren = children.isNotEmpty;
      final collapsed = hasChildren && collapsedIds.contains(book.id);
      out.add((
        book: book,
        depth: depth,
        hasChildren: hasChildren,
        isCollapsed: collapsed,
      ));
      if (!collapsed) visit(book.id, depth + 1);
    }
  }

  visit(null, 0);
  return out;
}

/// Cadeia da raiz até [notebookId] (inclusive), para breadcrumb (`A / B / C`).
List<Notebook> ancestorsOfNotebook(
  String notebookId,
  Iterable<Notebook> books,
) {
  final byId = {for (final b in books) b.id: b};
  final chain = <Notebook>[];
  final seen = <String>{};
  String? current = notebookId;
  while (current != null && seen.add(current)) {
    final item = byId[current];
    if (item == null) break;
    chain.add(item);
    current = item.parentNotebookId;
  }
  return chain.reversed.toList();
}

/// Caminho legível com `/` (ex.: `Estudos / Faculdade / Cálculo`).
String notebookPathLabel(Notebook book, Iterable<Notebook> books) {
  final chain = ancestorsOfNotebook(book.id, books);
  if (chain.isEmpty) return book.title;
  return chain.map((b) => b.title).join(' / ');
}

/// IDs de [notebookId] e de toda a sua subárvore (usado para impedir ciclos).
Set<String> descendantNotebookIds(String notebookId, Iterable<Notebook> books) {
  final byParent = <String?, List<String>>{};
  for (final b in books) {
    (byParent[b.parentNotebookId] ??= []).add(b.id);
  }
  final result = <String>{notebookId};
  final queue = <String>[notebookId];
  while (queue.isNotEmpty) {
    final current = queue.removeLast();
    for (final child in byParent[current] ?? const <String>[]) {
      if (result.add(child)) queue.add(child);
    }
  }
  return result;
}

/// Verdadeiro se [movingId] pode ser movido para dentro de [targetParentId]
/// sem criar ciclo.
bool canMoveNotebook({
  required String movingId,
  required String? targetParentId,
  required Iterable<Notebook> books,
}) {
  if (targetParentId == null) return true;
  return !descendantNotebookIds(movingId, books).contains(targetParentId);
}

/// Subpáginas diretas de [parentPageId] (`null` = páginas de topo do book).
List<NotePage> directChildPages(
  String? parentPageId,
  Iterable<NotePage> pages,
) {
  final ids = {for (final p in pages) p.id};
  return [
    for (final page in pages)
      if ((ids.contains(page.parentPageId) ? page.parentPageId : null) ==
          parentPageId)
        page,
  ]..sort((a, b) {
    final byOrder = a.sortOrder.compareTo(b.sortOrder);
    return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
  });
}

/// Cadeia de páginas da página raiz do book até [pageId] (inclusive), para
/// breadcrumb (`Programação / Topicos: / Estrutura de Dados`).
List<NotePage> ancestorsOfPage(String pageId, Iterable<NotePage> pages) {
  final byId = {for (final p in pages) p.id: p};
  final chain = <NotePage>[];
  final seen = <String>{};
  String? current = pageId;
  while (current != null && seen.add(current)) {
    final item = byId[current];
    if (item == null) break;
    chain.add(item);
    current = item.parentPageId;
  }
  return chain.reversed.toList();
}
