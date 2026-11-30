import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/features/tasks/routine_history_logic.dart';

TaskCompletion _c(
  String id,
  DateTime occurrence, {
  OccurrenceStatus status = OccurrenceStatus.concluida,
}) => TaskCompletion(
  id: id,
  createdAt: occurrence,
  updatedAt: occurrence,
  dirty: true,
  taskId: 'r1',
  occurrence: occurrence,
  status: status,
);

void main() {
  final today = DateTime(2026, 11, 23); // segunda-feira
  final items = [
    _c('mon16', DateTime(2026, 11, 16)),
    _c('tue17', DateTime(2026, 11, 17), status: OccurrenceStatus.naoConcluida),
    _c('wed18', DateTime(2026, 11, 18)),
    _c('thu19', DateTime(2026, 11, 19), status: OccurrenceStatus.naoConcluida),
    _c('sun22', DateTime(2026, 11, 22)),
  ];

  test('summarizeRoutineHistory conta concluídas, não concluídas e taxa', () {
    final s = summarizeRoutineHistory(items);
    expect(s.done, 3);
    expect(s.missed, 2);
    expect(s.total, 5);
    expect(s.ratePercent, 60);

    final empty = summarizeRoutineHistory(const []);
    expect(empty.total, 0);
    expect(empty.ratePercent, 0);
  });

  test('filterRoutineHistory ordena do mais recente para o mais antigo', () {
    final all = filterRoutineHistory(items, today: today);
    expect(all.map((c) => c.id), ['sun22', 'thu19', 'wed18', 'tue17', 'mon16']);
  });

  test('filterRoutineHistory filtra por status', () {
    final done = filterRoutineHistory(
      items,
      filter: RoutineHistoryFilter.done,
      today: today,
    );
    expect(done.map((c) => c.id), ['sun22', 'wed18', 'mon16']);

    final missed = filterRoutineHistory(
      items,
      filter: RoutineHistoryFilter.missed,
      today: today,
    );
    expect(missed.map((c) => c.id), ['thu19', 'tue17']);
  });

  test(
    'filterRoutineHistory busca por data, dia da semana e termo relativo',
    () {
      expect(
        filterRoutineHistory(
          items,
          query: '19/11',
          today: today,
        ).map((c) => c.id),
        ['thu19'],
      );
      expect(
        filterRoutineHistory(
          items,
          query: 'quinta',
          today: today,
        ).map((c) => c.id),
        ['thu19'],
      );
      expect(
        filterRoutineHistory(
          items,
          query: 'terca 17',
          today: today,
        ).map((c) => c.id),
        ['tue17'],
      );
      expect(
        filterRoutineHistory(
          items,
          query: 'ontem',
          today: today,
        ).map((c) => c.id),
        ['sun22'],
      );
      expect(
        filterRoutineHistory(
          items,
          query: 'thu',
          today: today,
          lang: 'en',
        ).map((c) => c.id),
        ['thu19'],
      );
    },
  );

  test('filterRoutineHistory filtra por data exata selecionada', () {
    final picked = filterRoutineHistory(
      items,
      pickedDay: DateTime(2026, 11, 18, 15, 30),
      today: today,
    );
    expect(picked.map((c) => c.id), ['wed18']);
  });
}
