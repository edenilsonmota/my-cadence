/// O que o card das Métricas conta: regras simples sobre os dados do aparelho
/// (sem rede e sem IA). Puro, sem Flutter; os textos ficam em
/// `insight_text.dart`.
library;

import 'dart:math' as math;

import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import '../pomodoro/pomodoro_logic.dart';
import 'stats_logic.dart';

enum DayPart { morning, afternoon, night }

/// Uma observação. Quanto maior [score], mais cedo aparece.
sealed class Insight {
  const Insight(this.score);

  final int score;

  /// Algo que ficou para trás: vai no card vermelho, separado do resto.
  bool get behind => false;
}

/// Foco do período; [before] é `null` quando não há com o que comparar.
class FocusPace extends Insight {
  const FocusPace({required this.total, this.before}) : super(100);

  final Duration total;
  final Duration? before;

  Duration get diff => total - (before ?? total);
}

/// Tarefas concluídas (abre o card quando não houve foco).
class DonePace extends Insight {
  const DonePace({required this.count, this.before}) : super(56);

  final int count;
  final int? before;
}

/// A tag com mais tempo; [overtaken] é a que liderava antes, se mudou.
class LeadTag extends Insight {
  const LeadTag({required this.tagId, required this.total, this.overtaken})
    : super(overtaken == null ? 72 : 78);

  final String tagId;
  final Duration total;
  final String? overtaken;
}

/// Uma tag que mudou bastante em relação ao período anterior.
class TagChange extends Insight {
  TagChange({required this.tagId, required this.total, required this.before})
    : super(74);

  final String tagId;
  final Duration total;
  final Duration before;

  bool get up => total > before;

  @override
  bool get behind => !up;
}

/// Onde o período termina se o ritmo continuar, e quanto deu o anterior.
class Projection extends Insight {
  const Projection({required this.total, required this.before}) : super(66);

  final Duration total;
  final Duration before;
}

/// Meta de foco de hoje; [left] zero = batida.
class TodayGoal extends Insight {
  TodayGoal(this.left) : super(left == Duration.zero ? 65 : 70);

  final Duration left;
}

/// Quanto as tarefas passam ([percent] > 0) ou ficam abaixo do previsto; numa
/// tag ou, com [tagId] nulo, em todas.
class EstimateBias extends Insight {
  const EstimateBias({required this.percent, this.tagId}) : super(64);

  final int percent;
  final String? tagId;
}

class RoutinePerfect extends Insight {
  const RoutinePerfect({required this.task, required this.count}) : super(58);

  final Task task;
  final int count;
}

class RoutineMissed extends Insight {
  const RoutineMissed({
    required this.task,
    required this.missed,
    required this.total,
  }) : super(82);

  final Task task;
  final int missed;
  final int total;

  @override
  bool get behind => true;
}

/// O dia da semana em que a rotina mais falha (1 = segunda).
class RoutineWeekday extends Insight {
  const RoutineWeekday({required this.task, required this.weekday}) : super(68);

  final Task task;
  final int weekday;

  @override
  bool get behind => true;
}

class FocusDayPart extends Insight {
  const FocusDayPart({required this.part, required this.percent}) : super(50);

  final DayPart part;
  final int percent;
}

/// Tarefas com o prazo vencido há mais de uma semana.
class LongOverdue extends Insight {
  const LongOverdue(this.count) : super(78);

  final int count;

  @override
  bool get behind => true;
}

/// Quanto do que estava marcado para o período passou sem fazer.
class MissedTotal extends Insight {
  const MissedTotal({required this.missed, required this.total}) : super(90);

  final int missed;
  final int total;

  @override
  bool get behind => true;
}

/// O mesmo por tag, da que mais faltou para a que menos faltou.
class MissedTags extends Insight {
  const MissedTags(this.tags) : super(84);

  final List<({String tagId, int missed, int total})> tags;

  @override
  bool get behind => true;
}

/// Tarefas comuns do período que passaram do dia.
class MissedTasks extends Insight {
  const MissedTasks(this.tasks) : super(80);

  final List<Task> tasks;

  @override
  bool get behind => true;
}

// ─── Limites: diferença pequena não vira notícia ─────────────────────────────

/// Menos que isto no período anterior não serve de comparação.
const _minBase = Duration(minutes: 30);
const _minDiff = Duration(minutes: 15);
const _minTagDrop = Duration(hours: 1);
const _minTasks = 3;

/// Observações do período, da mais para a menos importante. Vazia = ainda não
/// há dados.
List<Insight> buildInsights({
  required StatsPeriod period,
  required DateTime today,
  required DateTime now,
  required List<Task> tasks,
  required List<PomodoroSession> sessions,
  required List<TaskCompletion> completions,
  required Map<String, Set<String>> tagsOf,
  required Set<String> tagIds,
  int goalMinutes = 0,
}) {
  final range = periodRange(period, today);
  final before = previousRange(period, today, now);
  final total = focusBetween(sessions, range.from, range.to, now);
  final prior = focusBetween(sessions, before.from, before.to, now);
  final comparable = prior >= _minBase;

  final insights = <Insight>[
    if (total.inMinutes > 0)
      FocusPace(total: total, before: comparable ? prior : null),
    ?_done(tasks, range, before),
    ..._tags(
      sessions: sessions,
      range: range,
      before: before,
      comparable: comparable,
      parentOf: {for (final t in tasks) t.id: t.parentId},
      tagsOf: tagsOf,
      tagIds: tagIds,
      now: now,
    ),
    ?_projection(period, range, total, sessions, today, now),
    if (goalMinutes > 0 && period == StatsPeriod.semana)
      ?_goal(sessions, today, now, goalMinutes),
    ?_estimates(tasks, sessions, range, tagsOf, tagIds, now),
    ..._routines(tasks, completions, range, today),
    ?_dayPart(sessions, range, now),
    ..._missed(tasks, completions, range, today, tagsOf, tagIds),
    ?_overdue(tasks, today),
  ];
  // `sort` não garante a ordem dos empates: o índice desempata.
  final order = {for (final (i, x) in insights.indexed) x: i};
  return insights..sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : order[a]!.compareTo(order[b]!);
  });
}

/// Divide as observações nas "falas" do card. A primeira abre com o resumo do
/// período e traz até duas outras; as próximas, duas por vez. A segunda
/// observação gira com o dia, para o card não repetir sempre a mesma coisa.
List<List<Insight>> insightPages(List<Insight> insights, DateTime today) {
  if (insights.isEmpty) return const [];
  final rest = [...insights];
  final head = rest.firstWhere(
    (x) => x is FocusPace,
    orElse: () =>
        rest.firstWhere((x) => x is DonePace, orElse: () => rest.first),
  );
  rest.remove(head);
  if (rest.length > 2) {
    final turn = DateTime.utc(today.year, today.month, today.day);
    final day = turn.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    final pick = 1 + day % (rest.length > 3 ? 3 : rest.length - 1);
    rest.insert(1, rest.removeAt(pick));
  }
  return [
    [head, ...rest.take(2)],
    for (var i = 2; i < rest.length; i += 2) rest.skip(i).take(2).toList(),
  ];
}

// ─── Regras ──────────────────────────────────────────────────────────────────

DonePace? _done(List<Task> tasks, StatsRange range, StatsRange before) {
  int count(StatsRange r) => tasks
      .where(
        (t) =>
            t.status == TaskStatus.feita &&
            t.recurrenceRule == null &&
            _within(t.completedAt, r),
      )
      .length;
  final done = count(range);
  final prior = count(before);
  return done == 0
      ? null
      : DonePace(count: done, before: prior == 0 ? null : prior);
}

Iterable<Insight> _tags({
  required List<PomodoroSession> sessions,
  required StatsRange range,
  required StatsRange before,
  required bool comparable,
  required Map<String, String?> parentOf,
  required Map<String, Set<String>> tagsOf,
  required Set<String> tagIds,
  required DateTime now,
}) sync* {
  // Só tags que ainda existem; a ordem é a do tempo.
  Map<String, Duration> totals(StatsRange r) => {
    for (final x in focusBy(
      sessions.where((s) => _within(s.startedAt, r)),
      (s) => tagsWithAncestors(s.taskId, parentOf, tagsOf),
      now,
    ))
      if (x.key != null && tagIds.contains(x.key) && x.total.inMinutes > 0)
        x.key!: x.total,
  };
  final current = totals(range);
  final prior = comparable ? totals(before) : const <String, Duration>{};

  final lead = current.keys.firstOrNull;
  // Com uma tag só, "quem puxou" não diz nada.
  if (lead != null && {...current.keys, ...prior.keys}.length > 1) {
    final old = prior.keys.firstOrNull;
    final overtook =
        old != null &&
        old != lead &&
        prior[old]! >= _minBase &&
        prior[old]! > (prior[lead] ?? Duration.zero);
    yield LeadTag(
      tagId: lead,
      total: current[lead]!,
      overtaken: overtook ? old : null,
    );
  }

  TagChange? up, down;
  for (final id in {...current.keys, ...prior.keys}) {
    final change = TagChange(
      tagId: id,
      total: current[id] ?? Duration.zero,
      before: prior[id] ?? Duration.zero,
    );
    final diff = (change.total - change.before).abs();
    if (change.up) {
      if (id != lead &&
          change.before > Duration.zero &&
          diff >= _minBase &&
          (up == null || diff > up.total - up.before)) {
        up = change;
      }
    } else if (change.before >= _minTagDrop &&
        change.total * 2 <= change.before &&
        (down == null || diff > down.before - down.total)) {
      down = change;
    }
  }
  if (down != null) yield down;
  if (up != null) yield up;
}

Projection? _projection(
  StatsPeriod period,
  StatsRange range,
  Duration total,
  List<PomodoroSession> sessions,
  DateTime today,
  DateTime now,
) {
  // Precisa de um pedaço do período já vivido e de outro por viver.
  final minDays = switch (period) {
    StatsPeriod.semana => 3,
    StatsPeriod.mes => 7,
    StatsPeriod.semestre => null,
  };
  if (minDays == null || total.inMinutes == 0) return null;
  final passed = now.difference(range.from);
  if (passed.inDays < minDays || range.to.difference(now).inDays < 1) {
    return null;
  }
  final from = switch (period) {
    StatsPeriod.semana => addDays(range.from, -7),
    _ => DateTime(range.from.year, range.from.month - 1),
  };
  final before = focusBetween(sessions, from, range.from, now);
  if (before < _minBase) return null;
  final minutes =
      total.inMinutes *
      range.to.difference(range.from).inMinutes /
      passed.inMinutes;
  // De 15 em 15 min: é estimativa, não conta exata.
  return Projection(
    total: Duration(minutes: (minutes / 15).round() * 15),
    before: before,
  );
}

TodayGoal? _goal(
  List<PomodoroSession> sessions,
  DateTime today,
  DateTime now,
  int goalMinutes,
) {
  final day = startOfDay(today);
  final done = focusBetween(sessions, day, addDays(day, 1), now).inMinutes;
  return TodayGoal(Duration(minutes: math.max(0, goalMinutes - done)));
}

EstimateBias? _estimates(
  List<Task> tasks,
  List<PomodoroSession> sessions,
  StatsRange range,
  Map<String, Set<String>> tagsOf,
  Set<String> tagIds,
  DateTime now,
) {
  final parentOf = {for (final t in tasks) t.id: t.parentId};
  // Só tarefas terminadas: as em andamento ainda vão gastar mais.
  final rows = [
    for (final r in estimatedVsDone(tasks, sessions, now))
      if (r.task.status == TaskStatus.feita &&
          _within(r.task.completedAt, range) &&
          r.done.inMinutes > 0)
        r,
  ];
  int? bias(Iterable<EstimateRow> group) {
    if (group.length < _minTasks) return null;
    final planned = group.fold(0, (a, r) => a + r.estimated.inMinutes);
    final done = group.fold(0, (a, r) => a + r.done.inMinutes);
    final percent = ((done - planned) * 100 / planned).round();
    return percent.abs() >= 20 ? percent : null;
  }

  final byTag = <String, List<EstimateRow>>{};
  for (final r in rows) {
    for (final id in tagsWithAncestors(r.task.id, parentOf, tagsOf)) {
      if (tagIds.contains(id)) (byTag[id] ??= []).add(r);
    }
  }
  EstimateBias? best;
  for (final MapEntry(:key, :value) in byTag.entries) {
    final percent = bias(value);
    if (percent != null && percent.abs() > (best?.percent.abs() ?? 0)) {
      best = EstimateBias(percent: percent, tagId: key);
    }
  }
  if (best != null) return best;
  final all = bias(rows);
  return all == null ? null : EstimateBias(percent: all);
}

Iterable<Insight> _routines(
  List<Task> tasks,
  List<TaskCompletion> completions,
  StatsRange range,
  DateTime today,
) sync* {
  RoutineRow? best, worst;
  for (final r in routineRows(tasks, completions, range, today)) {
    if (r.missed == 0 && r.done >= 3 && r.done > (best?.done ?? 0)) best = r;
    if (r.missed >= 2 &&
        r.missed >= r.done &&
        r.missed > (worst?.missed ?? 0)) {
      worst = r;
    }
  }
  if (worst != null) {
    yield RoutineMissed(
      task: worst.task,
      missed: worst.missed,
      total: worst.done + worst.missed,
    );
  }
  if (best != null) yield RoutinePerfect(task: best.task, count: best.done);

  // O dia que mais falha sai de todo o histórico recebido, e só vale quando
  // ele destoa dos outros dias da mesma rotina.
  final active = {
    for (final t in tasks)
      if (t.recurrenceRule != null && t.status.isActive) t.id: t,
  };
  final history = <String, List<TaskCompletion>>{};
  for (final c in completions) {
    if (active.containsKey(c.taskId)) (history[c.taskId] ??= []).add(c);
  }
  RoutineWeekday? hard;
  var hardRate = 0.5;
  for (final MapEntry(key: id, value: all) in history.entries) {
    bool missed(TaskCompletion c) => c.status == OccurrenceStatus.naoConcluida;
    final overall = all.where(missed).length / all.length;
    for (var day = 1; day <= 7; day++) {
      final onDay = all.where((c) => c.occurrence.weekday == day);
      if (onDay.length < 3) continue;
      final rate = onDay.where(missed).length / onDay.length;
      if (rate > hardRate && rate >= overall * 1.5) {
        hardRate = rate;
        hard = RoutineWeekday(task: active[id]!, weekday: day);
      }
    }
  }
  if (hard != null) yield hard;
}

FocusDayPart? _dayPart(
  List<PomodoroSession> sessions,
  StatsRange range,
  DateTime now,
) {
  final totals = <DayPart, int>{};
  var count = 0;
  for (final s in sessions) {
    if (s.kind != PomodoroKind.foco || !_within(s.startedAt, range)) continue;
    count++;
    final part = switch (s.startedAt.hour) {
      >= 5 && < 12 => DayPart.morning,
      >= 12 && < 18 => DayPart.afternoon,
      _ => DayPart.night,
    };
    totals[part] = (totals[part] ?? 0) + elapsed(s, now).inSeconds;
  }
  final sum = totals.values.fold(0, (a, b) => a + b);
  if (count < 5 || sum == 0) return null;
  final top = totals.entries.reduce((a, b) => b.value > a.value ? b : a);
  final percent = (top.value * 100 / sum).round();
  return percent < 60 ? null : FocusDayPart(part: top.key, percent: percent);
}

/// No máximo três tags: mais que isso vira lista, não conversa.
const _maxMissedTags = 3;

Iterable<Insight> _missed(
  List<Task> tasks,
  List<TaskCompletion> completions,
  StatsRange range,
  DateTime today,
  Map<String, Set<String>> tagsOf,
  Set<String> tagIds,
) sync* {
  final rows = plannedRows(tasks, completions, range, today);
  final missed = rows.fold(0, (a, r) => a + r.missed);
  if (missed == 0) return;
  final done = rows.fold(0, (a, r) => a + r.done);
  yield MissedTotal(missed: missed, total: missed + done);

  final parentOf = {for (final t in tasks) t.id: t.parentId};
  final byTag = <String, (int missed, int total)>{};
  for (final r in rows) {
    for (final id in tagsWithAncestors(r.task.id, parentOf, tagsOf)) {
      if (!tagIds.contains(id)) continue;
      final (m, t) = byTag[id] ?? (0, 0);
      byTag[id] = (m + r.missed, t + r.missed + r.done);
    }
  }
  final worst = byTag.entries.where((e) => e.value.$1 > 0).toList()
    ..sort((a, b) {
      final byMissed = b.value.$1.compareTo(a.value.$1);
      return byMissed != 0 ? byMissed : a.value.$2.compareTo(b.value.$2);
    });
  if (worst.isNotEmpty) {
    yield MissedTags([
      for (final e in worst.take(_maxMissedTags))
        (tagId: e.key, missed: e.value.$1, total: e.value.$2),
    ]);
  }

  final single = [
    for (final r in rows)
      if (r.task.recurrenceRule == null && r.missed > 0) r.task,
  ]..sort((a, b) => b.dueAt!.compareTo(a.dueAt!));
  if (single.isNotEmpty) yield MissedTasks(single);
}

LongOverdue? _overdue(List<Task> tasks, DateTime today) {
  final limit = addDays(startOfDay(today), -7);
  final count = tasks
      .where(
        (t) =>
            t.status.isActive &&
            t.recurrenceRule == null &&
            (t.dueAt?.isBefore(limit) ?? false),
      )
      .length;
  return count == 0 ? null : LongOverdue(count);
}

bool _within(DateTime? at, StatsRange r) =>
    at != null && !at.isBefore(r.from) && at.isBefore(r.to);

/// `true` se a diferença do foco merece ser dita ("a mais" ou "a menos").
bool isRelevantDiff(FocusPace pace) {
  final before = pace.before;
  if (before == null) return false;
  final diff = pace.diff.abs();
  return diff >= _minDiff && diff.inSeconds * 10 >= before.inSeconds;
}
