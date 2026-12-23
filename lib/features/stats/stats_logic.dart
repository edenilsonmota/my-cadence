/// Agregações das métricas: foco e rotinas. Puro, sem Flutter.
library;

import '../../core/calendar_layout.dart';
import '../../core/dates.dart';
import '../../core/recurrence.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import '../pomodoro/pomodoro_logic.dart';

// ─── Períodos ────────────────────────────────────────────────────────────────

/// Período escolhido no topo da tela; vale para tudo nela.
enum StatsPeriod { semana, mes, semestre }

/// Intervalo `[from, to)`.
typedef StatsRange = ({DateTime from, DateTime to});

/// O período que contém [today]: a semana (de segunda), o mês ou os últimos
/// seis meses.
StatsRange periodRange(StatsPeriod period, DateTime today) => switch (period) {
  StatsPeriod.semana => (
    from: weekStart(today),
    to: addDays(weekStart(today), 7),
  ),
  StatsPeriod.mes => (
    from: DateTime(today.year, today.month),
    to: DateTime(today.year, today.month + 1),
  ),
  StatsPeriod.semestre => (
    from: DateTime(today.year, today.month - 5),
    to: DateTime(today.year, today.month + 1),
  ),
};

/// O período anterior até o mesmo ponto em que o atual está em [now]: na
/// quarta ao meio-dia, a semana passada até quarta ao meio-dia. Comparar com
/// ela inteira daria sempre "a menos" no começo.
StatsRange previousRange(StatsPeriod period, DateTime today, DateTime now) {
  final current = periodRange(period, today);
  final from = switch (period) {
    StatsPeriod.semana => addDays(current.from, -7),
    StatsPeriod.mes => DateTime(today.year, today.month - 1),
    StatsPeriod.semestre => DateTime(today.year, today.month - 11),
  };
  final point = from.add(now.difference(current.from));
  return (from: from, to: point.isAfter(current.from) ? current.from : point);
}

/// Barras do gráfico: dias da semana, semanas do mês (cortadas nas pontas) ou
/// meses.
List<StatsRange> periodBars(StatsPeriod period, DateTime today) {
  final range = periodRange(period, today);
  final bars = <StatsRange>[];
  var start = range.from;
  while (start.isBefore(range.to)) {
    var end = switch (period) {
      StatsPeriod.semana => addDays(start, 1),
      StatsPeriod.mes => addDays(weekStart(start), 7),
      StatsPeriod.semestre => DateTime(start.year, start.month + 1),
    };
    if (end.isAfter(range.to)) end = range.to;
    bars.add((from: start, to: end));
    start = end;
  }
  return bars;
}

// ─── Foco ────────────────────────────────────────────────────────────────────

Iterable<PomodoroSession> _focus(Iterable<PomodoroSession> sessions) =>
    sessions.where((s) => s.kind == PomodoroKind.foco);

/// Foco total das sessões iniciadas em `[from, to)`.
Duration focusBetween(
  Iterable<PomodoroSession> sessions,
  DateTime from,
  DateTime to,
  DateTime now,
) {
  var total = Duration.zero;
  for (final s in _focus(sessions)) {
    if (!s.startedAt.isBefore(from) && s.startedAt.isBefore(to)) {
      total += elapsed(s, now);
    }
  }
  return total;
}

/// Foco agrupado por uma chave da sessão ([keysOf] pode devolver várias,
/// como as tags; sem chave, cai em `null`). Ordena do maior para o menor.
List<({String? key, Duration total})> focusBy(
  Iterable<PomodoroSession> sessions,
  Iterable<String?> Function(PomodoroSession) keysOf,
  DateTime now,
) {
  final totals = <String?, Duration>{};
  for (final s in _focus(sessions)) {
    final time = elapsed(s, now);
    final keys = keysOf(s).toList();
    for (final key in keys.isEmpty ? [null] : keys) {
      totals[key] = (totals[key] ?? Duration.zero) + time;
    }
  }
  final list = [
    for (final MapEntry(:key, :value) in totals.entries)
      (key: key, total: value),
  ]..sort((a, b) => b.total.compareTo(a.total));
  return list;
}

/// Tags que contam para o tempo de uma tarefa: as dela e as das tarefas
/// acima (subtarefa herda as tags da mãe). Uma tarefa com várias tags conta
/// o tempo inteiro em cada uma.
Set<String> tagsWithAncestors(
  String? taskId,
  Map<String, String?> parentOf,
  Map<String, Set<String>> tagsOf,
) {
  final result = <String>{};
  var current = taskId;
  var guard = 0;
  while (current != null && guard++ < 100) {
    result.addAll(tagsOf[current] ?? const {});
    current = parentOf[current];
  }
  return result;
}

typedef EstimateRow = ({Task task, Duration estimated, Duration done});

/// Tarefas com tempo estimado: estimado × foco feito (pomodoros e tempo
/// registrado à mão, somando as subtarefas), das mais recentes para as mais
/// antigas.
List<EstimateRow> estimatedVsDone(
  Iterable<Task> tasks,
  Iterable<PomodoroSession> sessions,
  DateTime now,
) {
  final parentOf = {for (final t in tasks) t.id: t.parentId};
  String? rootWithEstimate(String? id, Set<String> estimated) {
    var current = id;
    var guard = 0;
    while (current != null && guard++ < 100) {
      if (estimated.contains(current)) return current;
      current = parentOf[current];
    }
    return null;
  }

  final withEstimate = [
    for (final t in tasks)
      if ((t.estimatedMinutes ?? 0) > 0) t,
  ];
  final ids = {for (final t in withEstimate) t.id};
  final done = <String, Duration>{};
  for (final s in _focus(sessions)) {
    final root = rootWithEstimate(s.taskId, ids);
    if (root != null) {
      done[root] = (done[root] ?? Duration.zero) + elapsed(s, now);
    }
  }
  return [
    for (final t in withEstimate)
      (
        task: t,
        estimated: Duration(minutes: t.estimatedMinutes!),
        done: done[t.id] ?? Duration.zero,
      ),
  ]..sort((a, b) => b.task.createdAt.compareTo(a.task.createdAt));
}

// ─── Rotinas ─────────────────────────────────────────────────────────────────

/// Situação de uma rotina num dia: `null` = não era dia dela.
enum RoutineDay { feita, perdida, porVir }

typedef RoutineRow = ({
  Task task,
  int done,
  int missed,
  Map<DateTime, RoutineDay> days,
});

/// Cumprimento de cada rotina em [range]: o histórico ([completions]) mais as
/// ocorrências em aberto a partir do prazo atual. Em aberto antes de [today]
/// conta como perdida. Rotinas sem nada no período ficam de fora.
List<RoutineRow> routineRows(
  Iterable<Task> tasks,
  Iterable<TaskCompletion> completions,
  StatsRange range,
  DateTime today,
) {
  final history = <String, List<TaskCompletion>>{};
  for (final c in completions) {
    (history[c.taskId] ??= []).add(c);
  }
  final day0 = startOfDay(today);
  final rows = <RoutineRow>[];
  for (final task in tasks) {
    final rule = task.recurrenceRule == null
        ? null
        : RecurrenceRule.tryParse(task.recurrenceRule!);
    if (rule == null) continue;
    final days = <DateTime, RoutineDay>{};
    if (task.status.isActive) {
      DateTime? next = task.dueAt;
      while (next != null && next.isBefore(range.to)) {
        final day = startOfDay(next);
        if (!day.isBefore(range.from)) {
          days[day] = day.isBefore(day0)
              ? RoutineDay.perdida
              : RoutineDay.porVir;
        }
        next = rule.next(next);
      }
    }
    for (final c in history[task.id] ?? const <TaskCompletion>[]) {
      final day = startOfDay(c.occurrence);
      if (day.isBefore(range.from) || !day.isBefore(range.to)) continue;
      days[day] = c.status == OccurrenceStatus.naoConcluida
          ? RoutineDay.perdida
          : RoutineDay.feita;
    }
    if (days.isEmpty) continue;
    int count(RoutineDay d) => days.values.where((v) => v == d).length;
    rows.add((
      task: task,
      done: count(RoutineDay.feita),
      missed: count(RoutineDay.perdida),
      days: days,
    ));
  }
  return rows;
}

// ─── Variação ────────────────────────────────────────────────────────────────

/// Variação de tempo entre o período atual e o anterior: "+15 min", "−1 h 05
/// min" ou "igual". `up` é `null` quando não mudou.
({String text, bool? up}) durationDelta(Duration current, Duration previous) {
  final diff = current - previous;
  if (diff.inMinutes == 0) return (text: 'igual', up: null);
  final abs = diff.abs();
  final h = abs.inHours, m = abs.inMinutes % 60;
  final value = h == 0 ? '$m min' : '$h h ${m.toString().padLeft(2, '0')} min';
  return (text: '${diff.isNegative ? '−' : '+'}$value', up: !diff.isNegative);
}
