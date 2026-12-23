import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/features/stats/stats_logic.dart';

import '../tasks/fixtures.dart';

DateTime d(int day, [int h = 0, int m = 0]) => DateTime(2026, 11, day, h, m);

var _n = 0;

PomodoroSession session(
  DateTime start,
  int minutes, {
  PomodoroKind kind = PomodoroKind.foco,
  String? taskId,
  bool completed = true,
  bool manual = false,
  int pausedMs = 0,
}) => PomodoroSession(
  id: 's${_n++}',
  createdAt: start,
  updatedAt: start,
  dirty: true,
  taskId: taskId,
  kind: kind,
  startedAt: start,
  endedAt: start.add(Duration(minutes: minutes, milliseconds: pausedMs)),
  plannedMinutes: 25,
  pausedTotalMs: pausedMs,
  completed: completed,
  manual: manual,
);

TaskCompletion done(
  DateTime occurrence, {
  OccurrenceStatus status = OccurrenceStatus.concluida,
}) => TaskCompletion(
  id: 'k${_n++}',
  createdAt: occurrence,
  updatedAt: occurrence,
  dirty: true,
  taskId: 't',
  occurrence: occurrence,
  status: status,
);

void main() {
  final now = d(24, 12);

  group('períodos', () {
    test(
      'barras: dias da semana, semanas do mês cortadas nas pontas, meses',
      () {
        final week = periodBars(StatsPeriod.semana, now);
        expect(week.map((b) => b.from), [for (var i = 23; i < 30; i++) d(i)]);
        final month = periodBars(StatsPeriod.mes, now);
        expect(month.first, (from: d(1), to: d(2))); // 1/11 é domingo
        expect(month.last, (from: d(30), to: DateTime(2026, 12)));
        expect(month, hasLength(6));
        final half = periodBars(StatsPeriod.semestre, DateTime(2027, 2, 5));
        expect(half.first.from, DateTime(2026, 9));
        expect(half, hasLength(6));
      },
    );

    test('o anterior vai só até o mesmo ponto do atual', () {
      expect(previousRange(StatsPeriod.semana, now, now), (
        from: d(16),
        to: d(17, 12),
      ));
      // 31 de março não passa do fim de fevereiro.
      final end = DateTime(2026, 3, 31, 12);
      expect(previousRange(StatsPeriod.mes, end, end), (
        from: DateTime(2026, 2),
        to: DateTime(2026, 3),
      ));
    });
  });

  group('foco', () {
    final sessions = [
      session(d(22, 9), 25, taskId: 'a'),
      session(d(24, 9), 25, taskId: 'a'),
      session(d(24, 10), 20, taskId: 'b', completed: false),
      // Pausa de 5 min não conta.
      session(d(24, 11), 25, taskId: 'b', pausedMs: 5 * 60000),
      session(d(24, 11, 30), 5, kind: PomodoroKind.pausaCurta),
      session(d(10, 9), 25), // semana anterior
    ];

    test('por barra, só foco e sem pausas', () {
      final bars = periodBars(StatsPeriod.semana, now);
      expect(
        bars
            .take(3)
            .map((b) => focusBetween(sessions, b.from, b.to, now).inMinutes),
        [0, 70, 0],
      );
      final range = periodRange(StatsPeriod.mes, now);
      expect(focusBetween(sessions, range.from, range.to, now).inMinutes, 120);
    });

    test('sessão em andamento conta até agora', () {
      final running = PomodoroSession(
        id: 'x',
        createdAt: now,
        updatedAt: now,
        dirty: true,
        kind: PomodoroKind.foco,
        startedAt: d(24, 11, 50),
        plannedMinutes: 25,
        pausedTotalMs: 0,
        completed: false,
        manual: false,
      );
      expect(focusBetween([running], d(24), d(25), now).inMinutes, 10);
    });

    test('focusBy agrupa, inclui "sem chave" e ordena', () {
      final byTask = focusBy(sessions, (s) => [s.taskId], now);
      expect(byTask.map((r) => (r.key, r.total.inMinutes)), [
        ('a', 50),
        ('b', 45),
        (null, 25),
      ]);
      // Várias chaves (tags): o tempo conta para cada uma.
      final byTag = focusBy(
        sessions.where((s) => s.taskId == 'a'),
        (s) => ['x', 'y'],
        now,
      );
      expect(byTag.map((r) => r.total.inMinutes), [50, 50]);
    });

    test(
      'estimado × feito soma todo o foco das subtarefas, inclusive manual',
      () {
        final tasks = [
          makeTask('a').copyWith(estimatedMinutes: const Value(240)),
          makeTask('a1', parentId: 'a'),
          makeTask('b'),
        ];
        final rows = estimatedVsDone(tasks, [
          session(d(24, 9), 25, taskId: 'a'),
          session(d(24, 10), 25, taskId: 'a1'),
          session(d(24, 11), 10, taskId: 'a1', completed: false),
          session(d(24, 12), 25, taskId: 'b'),
          session(d(24, 13), 120, taskId: 'a', manual: true),
        ], now);
        expect(
          rows.map((r) => (r.task.id, r.estimated.inMinutes, r.done.inMinutes)),
          [('a', 240, 180)],
        );
      },
    );

    test('tempo manual soma no foco', () {
      final manual = session(d(24, 14), 90, taskId: 'a', manual: true);
      expect(focusBetween([manual], d(24), d(25), now).inMinutes, 90);
    });

    test('tags: várias contam cada uma e subtarefa herda as da mãe', () {
      final parentOf = {'estudo': null, 'aula': 'estudo', 'prog': null};
      final tagsOf = {
        'estudo': {'estudos', 'ingles'},
        'prog': {'estudos', 'programacao'},
      };
      final all = [
        session(d(24, 9), 60, taskId: 'aula'), // sem tag própria
        session(d(24, 11), 30, taskId: 'prog'),
      ];
      final byTag = focusBy(
        all,
        (s) => tagsWithAncestors(s.taskId, parentOf, tagsOf),
        now,
      );
      expect(
        {for (final r in byTag) r.key: r.total.inMinutes},
        {'estudos': 90, 'ingles': 60, 'programacao': 30},
      );
    });
  });

  test('rotinas: histórico mais as ocorrências em aberto', () {
    final range = periodRange(StatsPeriod.semana, d(26));
    final rows = routineRows(
      [
        // Em aberto desde quarta (25): perdida, e o resto está por vir.
        makeTask('t', dueAt: d(25, 7), recurrenceRule: 'FREQ=DAILY'),
        makeTask('solta', dueAt: d(25)),
        makeTask('fora', dueAt: DateTime(2027), recurrenceRule: 'FREQ=DAILY'),
      ],
      [
        done(d(23, 7)),
        done(d(24, 7), status: OccurrenceStatus.naoConcluida),
        done(d(20, 7)), // semana anterior
      ],
      range,
      d(26),
    );
    final row = rows.single;
    expect((row.done, row.missed), (1, 2));
    expect(row.days, {
      d(23): RoutineDay.feita,
      d(24): RoutineDay.perdida,
      d(25): RoutineDay.perdida,
      for (var i = 26; i < 30; i++) d(i): RoutineDay.porVir,
    });
  });

  test('variação em relação ao período anterior', () {
    expect(
      durationDelta(const Duration(minutes: 50), const Duration(minutes: 35)),
      (text: '+15 min', up: true),
    );
    expect(durationDelta(Duration.zero, const Duration(minutes: 65)), (
      text: '−1 h 05 min',
      up: false,
    ));
    expect(
      durationDelta(const Duration(minutes: 5), const Duration(minutes: 5)),
      (text: 'igual', up: null),
    );
  });
}
