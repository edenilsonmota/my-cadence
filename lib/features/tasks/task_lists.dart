/// Montagem das listas de tarefas (o dia e a árvore de Tarefas). Puro, sem Flutter.
library;

import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';

// ─── Hoje ────────────────────────────────────────────────────────────────────

/// Hora em que a tarefa acontece: o início se tem, senão o prazo.
DateTime? taskMoment(Task t) => t.startAt ?? t.dueAt;

/// Ordem do dia: as com hora pelo horário, depois as de dia inteiro (abertas
/// antes das feitas, por prioridade e ordem manual).
List<Task> sortToday(Iterable<Task> tasks) => tasks.toList()
  ..sort((a, b) {
    if (a.hasTime != b.hasTime) return a.hasTime ? -1 : 1;
    if (a.hasTime) return taskMoment(a)!.compareTo(taskMoment(b)!);
    final aDone = a.status == TaskStatus.feita;
    if (aDone != (b.status == TaskStatus.feita)) return aDone ? 1 : -1;
    final byPriority = b.priority.compareTo(a.priority);
    if (byPriority != 0) return byPriority;
    return a.sortOrder.compareTo(b.sortOrder);
  });

// ─── Tarefas ─────────────────────────────────────────────────────────────────

enum TaskSort {
  manual('Manual'),
  prazo('Prazo'),
  prioridade('Prioridade'),
  criacao('Mais recentes'),
  titulo('Título');

  const TaskSort(this.label);
  final String label;
}

class TaskFilter {
  const TaskFilter({
    this.query = '',
    this.statuses = defaultStatuses,
    this.priorities = const {},
    this.tagIds = const {},
    this.sort = TaskSort.manual,
  });

  /// Pausadas aparecem (com selo) para não sumirem de vez; concluídas não.
  static const defaultStatuses = {
    TaskStatus.aFazer,
    TaskStatus.fazendo,
    TaskStatus.pausada,
  };

  /// Busca no título e nas notas (sem diferenciar maiúsculas nem acentos).
  final String query;

  // Conjunto vazio = sem filtro naquele critério.
  final Set<TaskStatus> statuses;
  final Set<int> priorities;

  /// A tarefa precisa ter ao menos uma destas tags.
  final Set<String> tagIds;
  final TaskSort sort;

  /// Quantos critérios (além da busca e da ordenação) diferem do padrão.
  int get activeCount =>
      (_sameSet(statuses, defaultStatuses) ? 0 : 1) +
      (priorities.isNotEmpty ? 1 : 0) +
      (tagIds.isNotEmpty ? 1 : 0);

  bool matches(Task task, Set<String> taskTagIds) {
    if (statuses.isNotEmpty && !statuses.contains(task.status)) return false;
    if (priorities.isNotEmpty && !priorities.contains(task.priority)) {
      return false;
    }
    if (tagIds.isNotEmpty && !taskTagIds.any(tagIds.contains)) return false;
    final q = normalize(query.trim());
    return q.isEmpty ||
        normalize(task.title).contains(q) ||
        normalize(task.notes ?? '').contains(q);
  }

  TaskFilter copyWith({
    String? query,
    Set<TaskStatus>? statuses,
    Set<int>? priorities,
    Set<String>? tagIds,
    TaskSort? sort,
  }) => TaskFilter(
    query: query ?? this.query,
    statuses: statuses ?? this.statuses,
    priorities: priorities ?? this.priorities,
    tagIds: tagIds ?? this.tagIds,
    sort: sort ?? this.sort,
  );
}

/// O que a aba Tarefas mostra.
enum TaskView { abertas, rotinas, feitas }

/// Grupos da lista de abertas.
enum TaskGroup { atrasadas, hoje, proximas, semData, pausadas }

/// Separa as tarefas da raiz por prazo; dentro dos grupos com data, por data.
Map<TaskGroup, List<TaskNode>> groupByDue(
  Iterable<TaskNode> nodes,
  DateTime today,
) {
  final day = startOfDay(today);
  final groups = {for (final g in TaskGroup.values) g: <TaskNode>[]};
  for (final node in nodes) {
    final due = node.task.dueAt ?? node.task.startAt;
    final group = node.task.status == TaskStatus.pausada
        ? TaskGroup.pausadas
        : due == null
        ? TaskGroup.semData
        : due.isBefore(day)
        ? TaskGroup.atrasadas
        : due.isBefore(addDays(day, 1))
        ? TaskGroup.hoje
        : TaskGroup.proximas;
    groups[group]!.add(node);
  }
  for (final group in [
    TaskGroup.atrasadas,
    TaskGroup.hoje,
    TaskGroup.proximas,
  ]) {
    final list = groups[group]!;
    // Ordenação estável: no mesmo horário, vale a ordem que veio.
    final order = {for (final (i, n) in list.indexed) n: i};
    list.sort(
      (a, b) => _then(
        taskMoment(a.task)!.compareTo(taskMoment(b.task)!),
        order[a]!.compareTo(order[b]!),
      ),
    );
  }
  return groups..removeWhere((_, list) => list.isEmpty);
}

/// Junta aos grupos as subtarefas atrasadas ou de hoje ([due]), que na árvore
/// ficariam escondidas dentro da tarefa mãe, e põe o dia em ordem.
Map<TaskGroup, List<TaskNode>> withDueSubtasks(
  Map<TaskGroup, List<TaskNode>> groups,
  Iterable<Task> due,
  DateTime today,
) {
  final extra = groupByDue([
    for (final t in due)
      if (t.parentId != null && t.status.isActive)
        TaskNode(t, const [], matches: true),
  ], today);
  final merged = {
    for (final g in TaskGroup.values) g: [...?groups[g], ...?extra[g]],
  };
  final nodes = {for (final n in merged[TaskGroup.hoje]!) n.task.id: n};
  merged[TaskGroup.hoje] = [
    for (final t in sortToday(nodes.values.map((n) => n.task))) nodes[t.id]!,
  ];
  return merged..removeWhere((_, list) => list.isEmpty);
}

/// Todas as rotinas da árvore, em qualquer nível, pela próxima data.
List<TaskNode> routineNodes(List<TaskNode> tree) {
  final found = <TaskNode>[];
  void visit(List<TaskNode> level) {
    for (final node in level) {
      if (node.matches && node.task.recurrenceRule != null) {
        found.add(node);
      } else {
        visit(node.children);
      }
    }
  }

  visit(tree);
  int byDue(TaskNode a, TaskNode b) {
    final da = a.task.dueAt, db = b.task.dueAt;
    if (da == null || db == null) return da == db ? 0 : (da == null ? 1 : -1);
    return da.compareTo(db);
  }

  return found..sort(byDue);
}

/// Feitas que casam com o filtro, da mais recente para a mais antiga.
List<Task> doneTasks(
  Iterable<Task> tasks,
  TaskFilter filter,
  Map<String, Set<String>> tagIdsByTask,
) {
  final done = filter.copyWith(statuses: {TaskStatus.feita});
  DateTime when(Task t) => t.completedAt ?? t.updatedAt;
  return [
    for (final t in tasks)
      if (done.matches(t, tagIdsByTask[t.id] ?? const {})) t,
  ]..sort((a, b) => when(b).compareTo(when(a)));
}

class TaskNode {
  const TaskNode(this.task, this.children, {required this.matches});

  final Task task;
  final List<TaskNode> children;

  /// `false` quando a tarefa só aparece porque uma subtarefa casou com o filtro.
  final bool matches;
}

/// Monta a árvore filtrada e ordenada. Uma tarefa aparece se casa com o filtro
/// ou se alguma descendente casa (para manter o contexto).
List<TaskNode> buildTaskTree(
  List<Task> tasks,
  TaskFilter filter,
  Map<String, Set<String>> tagIdsByTask,
) {
  final ids = {for (final t in tasks) t.id};
  final childrenOf = <String?, List<Task>>{};
  for (final task in tasks) {
    // Pai ausente (não deveria acontecer) vira raiz.
    final parent = ids.contains(task.parentId) ? task.parentId : null;
    (childrenOf[parent] ??= []).add(task);
  }

  List<TaskNode> build(String? parentId) {
    final nodes = <TaskNode>[];
    for (final task in sortTasks(
      childrenOf[parentId] ?? const [],
      filter.sort,
    )) {
      final children = build(task.id);
      final matches = filter.matches(task, tagIdsByTask[task.id] ?? const {});
      if (matches || children.isNotEmpty) {
        nodes.add(TaskNode(task, children, matches: matches));
      }
    }
    return nodes;
  }

  return build(null);
}

List<Task> sortTasks(Iterable<Task> tasks, TaskSort sort) {
  final list = tasks.toList();
  int manual(Task a, Task b) {
    final byOrder = a.sortOrder.compareTo(b.sortOrder);
    return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
  }

  int byDue(Task a, Task b) {
    final da = a.dueAt, db = b.dueAt;
    if (da == null && db == null) return 0;
    if (da == null) return 1; // sem prazo vai para o fim
    if (db == null) return -1;
    return da.compareTo(db);
  }

  final Comparator<Task> compare = switch (sort) {
    TaskSort.manual => manual,
    TaskSort.prazo => (a, b) => _then(byDue(a, b), manual(a, b)),
    TaskSort.prioridade => (a, b) => _then(
      b.priority.compareTo(a.priority),
      _then(byDue(a, b), manual(a, b)),
    ),
    // UUID v7 é ordenável pelo momento da criação.
    TaskSort.criacao => (a, b) => b.id.compareTo(a.id),
    TaskSort.titulo => (a, b) => _then(
      normalize(a.title).compareTo(normalize(b.title)),
      manual(a, b),
    ),
  };
  return list..sort(compare);
}

int _then(int first, int second) => first != 0 ? first : second;

bool _sameSet<T>(Set<T> a, Set<T> b) =>
    a.length == b.length && a.containsAll(b);

const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ç': 'c', 'ñ': 'n',
};

/// Minúsculas e sem acentos, para busca e ordenação por título.
String normalize(String text) {
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}
