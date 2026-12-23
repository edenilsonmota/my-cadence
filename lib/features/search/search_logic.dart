/// Busca nas tarefas. Puro, sem Flutter.
library;

import '../../data/db/database.dart';
import '../tasks/task_lists.dart' show normalize;

/// Um resultado: a tarefa ([id]), o título e um trecho com o termo
/// ([snippet], quando o termo não está no título).
typedef SearchHit = ({String id, String title, String? snippet});

/// Trecho de [text] em volta da primeira ocorrência de [query] (sem
/// diferenciar maiúsculas e acentos), com reticências; `null` se não houver.
String? snippetAround(String text, String query, {int radius = 40}) {
  final q = normalize(query.trim());
  if (q.isEmpty) return null;
  // `normalize` troca letra por letra, então as posições batem com [text].
  final i = normalize(text).indexOf(q);
  if (i < 0) return null;
  var start = (i - radius).clamp(0, text.length);
  var end = (i + q.length + radius).clamp(0, text.length);
  // Não corta palavra no meio.
  while (start > 0 && text[start - 1] != ' ') {
    start--;
  }
  while (end < text.length && text[end - 1] != ' ' && text[end] != ' ') {
    end++;
  }
  return '${start > 0 ? '…' : ''}${text.substring(start, end).trim()}'
      '${end < text.length ? '…' : ''}';
}

/// Busca [query] (mín. 2 letras) no título e nas notas das tarefas e devolve
/// até [limit] resultados. Quem casa no título vem antes.
List<SearchHit> searchTasks(
  String query,
  Iterable<Task> tasks, {
  int limit = 20,
}) {
  final q = normalize(query.trim());
  if (q.length < 2) return const [];
  bool has(String? text) => text != null && normalize(text).contains(q);

  final inTitle = <SearchHit>[], inNotes = <SearchHit>[];
  for (final t in tasks) {
    if (t.deletedAt != null) continue;
    if (has(t.title)) {
      inTitle.add((id: t.id, title: t.title, snippet: null));
    } else if (has(t.notes)) {
      inNotes.add((
        id: t.id,
        title: t.title,
        snippet: snippetAround(t.notes!, query),
      ));
    }
  }
  return [...inTitle, ...inNotes].take(limit).toList();
}
