import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/app/l10n/l10n.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/features/stats/insight_text.dart';
import 'package:my_cadence/features/stats/insights.dart';
import 'package:my_cadence/features/stats/stats_logic.dart';

import '../tasks/fixtures.dart';

// Novembro de 2026: 16 e 23 são segundas. "Agora" é quinta, 26, meio-dia.
DateTime d(int day, [int h = 0, int m = 0]) => DateTime(2026, 11, day, h, m);
final now = d(26, 12);

var _n = 0;

PomodoroSession focus(DateTime start, int minutes, [String? taskId]) =>
    PomodoroSession(
      id: 's${_n++}',
      createdAt: start,
      updatedAt: start,
      dirty: true,
      taskId: taskId,
      kind: PomodoroKind.foco,
      startedAt: start,
      endedAt: start.add(Duration(minutes: minutes)),
      plannedMinutes: minutes,
      pausedTotalMs: 0,
      completed: true,
      manual: false,
    );

TaskCompletion occurrence(DateTime day, {required bool done}) => TaskCompletion(
  id: 'k${_n++}',
  createdAt: day,
  updatedAt: day,
  dirty: true,
  taskId: 'r',
  occurrence: day,
  status: done ? OccurrenceStatus.concluida : OccurrenceStatus.naoConcluida,
);

Task finished(String id, DateTime at, {int? estimate}) => makeTask(
  id,
  status: TaskStatus.feita,
).copyWith(completedAt: Value(at), estimatedMinutes: Value(estimate));

const tagsOf = {
  'a': {'trabalho'},
  'b': {'estudo'},
};

List<Insight> build({
  List<Task> tasks = const [],
  List<PomodoroSession> sessions = const [],
  List<TaskCompletion> completions = const [],
  Map<String, Set<String>> links = tagsOf,
  StatsPeriod period = StatsPeriod.semana,
  int goal = 0,
}) => buildInsights(
  period: period,
  today: d(26),
  now: now,
  tasks: tasks,
  sessions: sessions,
  completions: completions,
  tagsOf: links,
  tagIds: {'trabalho', 'estudo'},
  goalMinutes: goal,
);

T? only<T extends Insight>(List<Insight> all) => all.whereType<T>().firstOrNull;

void main() {
  test('sem dados não há o que contar', () {
    expect(build(), isEmpty);
    expect(insightPages(const [], d(26)), isEmpty);
  });

  test('foco compara até o mesmo ponto e ignora diferença pequena', () {
    final up = only<FocusPace>(
      build(
        sessions: [
          focus(d(24, 9), 120),
          focus(d(17, 9), 60),
          focus(d(20, 9), 300), // sexta passada: depois deste ponto
        ],
      ),
    )!;
    expect(up.before, const Duration(hours: 1));
    expect(isRelevantDiff(up), isTrue);

    final same = only<FocusPace>(
      build(sessions: [focus(d(24, 9), 65), focus(d(17, 9), 60)]),
    )!;
    expect(isRelevantDiff(same), isFalse);

    // Base pequena demais: não compara.
    final first = only<FocusPace>(
      build(sessions: [focus(d(24, 9), 65), focus(d(17, 9), 10)]),
    )!;
    expect(first.before, isNull);
  });

  test('tag que passou na frente, a que caiu e a tag excluída', () {
    final sessions = [
      focus(d(24, 9), 200, 'a'),
      focus(d(24, 14), 20, 'b'),
      focus(d(17, 9), 60, 'a'),
      focus(d(17, 14), 120, 'b'),
    ];
    final all = build(
      tasks: [makeTask('a'), makeTask('b')],
      sessions: sessions,
    );
    final lead = only<LeadTag>(all)!;
    expect((lead.tagId, lead.overtaken), ('trabalho', 'estudo'));
    final change = only<TagChange>(all)!;
    expect((change.tagId, change.up), ('estudo', false));
    expect(change.behind, isTrue);

    final deleted = build(
      sessions: sessions,
      links: const {
        'a': {'excluida'},
      },
    );
    expect(only<LeadTag>(deleted), isNull);
  });

  test('projeção só com parte do período vivida, arredondada em 15 min', () {
    // 3,5 de 7 dias: o dobro.
    final p = only<Projection>(
      build(sessions: [focus(d(24, 9), 121), focus(d(20, 9), 90)]),
    )!;
    expect(p.total, const Duration(hours: 4));
    expect(p.before, const Duration(minutes: 90));
    expect(
      only<Projection>(
        build(sessions: [focus(d(24, 9), 121)], period: StatsPeriod.semestre),
      ),
      isNull,
    );
  });

  test('meta de hoje: falta, batida e só na semana', () {
    final sessions = [focus(d(26, 9), 50)];
    expect(
      only<TodayGoal>(build(sessions: sessions, goal: 60))!.left,
      const Duration(minutes: 10),
    );
    final done = only<TodayGoal>(build(sessions: sessions, goal: 45))!;
    expect(done.left, Duration.zero);
    expect(
      only<TodayGoal>(
        build(sessions: sessions, goal: 60, period: StatsPeriod.mes),
      ),
      isNull,
    );
  });

  test('previsto × feito: só terminadas, a partir de três', () {
    final tasks = [
      for (final id in ['x', 'y', 'z']) finished(id, d(25), estimate: 60),
    ];
    final sessions = [
      for (final id in ['x', 'y', 'z']) focus(d(24, 9), 90, id),
    ];
    final all = only<EstimateBias>(build(tasks: tasks, sessions: sessions))!;
    expect((all.percent, all.tagId), (50, null));

    final tagged = only<EstimateBias>(
      build(
        tasks: tasks,
        sessions: sessions,
        links: {
          for (final id in ['x', 'y', 'z']) id: {'trabalho'},
        },
      ),
    )!;
    expect(tagged.tagId, 'trabalho');
    expect(
      only<EstimateBias>(
        build(tasks: tasks.take(2).toList(), sessions: sessions),
      ),
      isNull,
    );
  });

  test('rotina em dia, rotina perdida e o dia que mais falha', () {
    final routine = makeTask('r', dueAt: d(27), recurrenceRule: 'FREQ=DAILY');
    final good = build(
      tasks: [routine],
      completions: [
        for (final day in [23, 24, 25]) occurrence(d(day), done: true),
      ],
    );
    expect(only<RoutinePerfect>(good)!.count, 3);

    final bad = build(
      tasks: [routine],
      completions: [
        occurrence(d(23), done: true),
        occurrence(d(24), done: false),
        occurrence(d(25), done: false),
      ],
    );
    final missed = only<RoutineMissed>(bad)!;
    expect((missed.missed, missed.total), (2, 3));

    // Quartas (4, 11, 18) sempre perdidas; os outros dias, feitos.
    final hard = build(
      tasks: [routine],
      completions: [
        for (var day = 1; day <= 21; day++)
          occurrence(d(day), done: d(day).weekday != DateTime.wednesday),
      ],
    );
    expect(only<RoutineWeekday>(hard)!.weekday, DateTime.wednesday);

    // Tudo perdido: nenhum dia se destaca.
    final flat = build(
      tasks: [routine],
      completions: [
        for (var day = 1; day <= 21; day++) occurrence(d(day), done: false),
      ],
    );
    expect(only<RoutineWeekday>(flat), isNull);
  });

  test('parte do dia e atrasadas há mais de uma semana', () {
    final morning = only<FocusDayPart>(
      build(
        sessions: [
          for (var i = 0; i < 4; i++) focus(d(24, 7 + i), 60),
          focus(d(25, 20), 60),
        ],
      ),
    )!;
    expect((morning.part, morning.percent), (DayPart.morning, 80));

    final overdue = build(
      tasks: [
        makeTask('v', dueAt: d(10)),
        makeTask('w', dueAt: d(20)),
        makeTask('p', dueAt: d(10), status: TaskStatus.pausada),
      ],
    );
    expect(only<LongOverdue>(overdue)!.count, 1);
  });

  test('o que ficou para trás: total, por tag e as tarefas do período', () {
    final all = build(
      tasks: [
        makeTask('a', dueAt: d(27), recurrenceRule: 'FREQ=DAILY'),
        makeTask('b', dueAt: d(24)),
        makeTask('sub', parentId: 'b', dueAt: d(25)),
        makeTask('hoje', dueAt: d(26)), // ainda dá tempo
        makeTask('p', dueAt: d(24), status: TaskStatus.pausada),
        finished('ok', d(25)).copyWith(dueAt: Value(d(24))),
      ],
      completions: [
        for (final (day, done) in [(23, true), (24, false), (25, true)])
          occurrence(d(day), done: done).copyWith(taskId: 'a'),
      ],
    );
    final total = only<MissedTotal>(all)!;
    expect((total.missed, total.total), (3, 6));
    // Subtarefa conta na tag da mãe; a tag com mais faltas vem antes.
    expect(only<MissedTags>(all)!.tags, [
      (tagId: 'estudo', missed: 2, total: 2),
      (tagId: 'trabalho', missed: 1, total: 3),
    ]);
    expect(only<MissedTasks>(all)!.tasks.map((t) => t.id), ['sub', 'b']);

    final behind = insightPages(all.where((x) => x.behind).toList(), d(26));
    expect(behind.first.take(2), [total, isA<MissedTags>()]);

    // Tudo em dia: nada em vermelho.
    final clean = build(
      tasks: [finished('ok', d(25)).copyWith(dueAt: Value(d(24)))],
    );
    expect(clean.where((x) => x.behind), isEmpty);
  });

  test('feitas do período: ocorrências e tarefas, com ou sem prazo', () {
    expect(
      doneCount(
        [
          makeTask('r', dueAt: d(27), recurrenceRule: 'FREQ=DAILY'),
          finished('x', d(25)),
          finished('antiga', d(10)),
        ],
        [occurrence(d(24), done: true), occurrence(d(25), done: false)],
        periodRange(StatsPeriod.semana, d(26)),
        d(26),
      ),
      2,
    );
  });

  group('falas', () {
    final all = <Insight>[
      const LeadTag(tagId: 'trabalho', total: Duration(hours: 2)),
      const LongOverdue(2),
      TodayGoal(const Duration(minutes: 10)),
      const EstimateBias(percent: 30),
      const DonePace(count: 3),
      const FocusDayPart(part: DayPart.night, percent: 70),
    ];

    test('abre com o resumo, e nada se perde', () {
      for (var day = 1; day <= 6; day++) {
        final pages = insightPages(all, d(day));
        expect(pages.first.first, isA<DonePace>());
        expect(pages.first, hasLength(3));
        expect(pages.expand((p) => p).toSet(), all.toSet());
      }
    });

    test('a segunda observação muda com o dia', () {
      final second = {
        for (var day = 1; day <= 3; day++) insightPages(all, d(day)).first[2],
      };
      expect(second.length, greaterThan(1));
    });
  });

  test('toda observação tem frase nos três idiomas', () {
    final task = makeTask('r', title: 'Ler');
    const h = Duration(hours: 1);
    final all = <Insight>[
      const FocusPace(total: h),
      const FocusPace(total: h, before: h),
      FocusPace(total: h * 2, before: h),
      FocusPace(total: h, before: h * 2),
      const DonePace(count: 1),
      const DonePace(count: 3, before: 1),
      const DonePace(count: 1, before: 3),
      const LeadTag(tagId: 't', total: h),
      const LeadTag(tagId: 't', total: h, overtaken: 'u'),
      TagChange(tagId: 't', total: h * 2, before: h),
      TagChange(tagId: 't', total: h, before: h * 2),
      TagChange(tagId: 't', total: Duration.zero, before: h),
      const Projection(total: h, before: h),
      TodayGoal(h),
      TodayGoal(Duration.zero),
      const EstimateBias(percent: 40),
      const EstimateBias(percent: -40),
      const EstimateBias(percent: 40, tagId: 't'),
      const EstimateBias(percent: -40, tagId: 't'),
      RoutinePerfect(task: task, count: 3),
      RoutineMissed(task: task, missed: 2, total: 3),
      RoutineWeekday(task: task, weekday: 5),
      const FocusDayPart(part: DayPart.morning, percent: 70),
      const LongOverdue(1),
      const MissedTotal(missed: 1, total: 4),
      const MissedTotal(missed: 3, total: 4),
      const MissedTags([(tagId: 't', missed: 2, total: 5)]),
      MissedTasks([task]),
      MissedTasks([task, task, task, task]),
    ];
    String say(Insight x, String lang, int day) => insightText(
      x,
      l10n: lookupAppLocalizations(Locale(lang)),
      lang: lang,
      period: StatsPeriod.semana,
      today: d(day),
      tagName: (id) => id == 't' ? 'Trabalho' : 'Estudo',
    ).replaceAll('\u00a0', ' ');
    for (final lang in ['pt', 'en', 'es']) {
      final texts = [
        for (final x in all)
          for (final day in [1, 2]) say(x, lang, day),
      ];
      expect(texts.where((t) => t.isEmpty || t.contains('{')), isEmpty);
    }
    expect(
      say(all[2], 'pt', 2),
      'Você focou 2 h, 1 h a mais que na semana passada até aqui.',
    );
    expect(
      say(all[12], 'pt', 1),
      'Nesse ritmo, a semana fecha em cerca de 1 h, contra 1 h na semana passada.',
    );
    expect(say(all[21], 'pt', 1), 'O dia mais difícil de Ler é sexta.');
    expect(say(all[21], 'en', 1), 'The hardest day for Ler is Friday.');
  });
}
