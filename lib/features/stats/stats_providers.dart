import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../tasks/task_providers.dart';
import 'stats_logic.dart';

/// Período escolhido no topo das Métricas.
final statsPeriodProvider = NotifierProvider<StatsPeriodNotifier, StatsPeriod>(
  StatsPeriodNotifier.new,
);

class StatsPeriodNotifier extends Notifier<StatsPeriod> {
  @override
  StatsPeriod build() => StatsPeriod.semana;

  void set(StatsPeriod p) => state = p;
}

enum FocusGroup { tarefa, tag }

final focusGroupProvider = NotifierProvider<FocusGroupNotifier, FocusGroup>(
  FocusGroupNotifier.new,
);

class FocusGroupNotifier extends Notifier<FocusGroup> {
  @override
  FocusGroup build() => FocusGroup.tag;

  void set(FocusGroup g) => state = g;
}

/// Sessões dos últimos 12 meses (os 6 da tela e os 6 da comparação).
final statsSessionsProvider = StreamProvider.autoDispose<List<PomodoroSession>>(
  (ref) {
    final today = ref.watch(todayProvider);
    return ref
        .watch(pomodoroRepositoryProvider)
        .watchSessionsBetween(
          DateTime(today.year, today.month - 11),
          addDays(today, 1),
        );
  },
);

/// Histórico das rotinas nos 6 meses da tela (e na semana atual, que pode
/// começar antes ou terminar depois do mês).
final statsCompletionsProvider =
    StreamProvider.autoDispose<List<TaskCompletion>>((ref) {
      final today = ref.watch(todayProvider);
      return ref
          .watch(tasksRepositoryProvider)
          .watchCompletionsBetween(
            periodRange(StatsPeriod.semestre, today).from,
            addDays(today, 7),
          );
    });
