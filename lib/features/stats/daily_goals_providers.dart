import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/clock.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../tasks/task_providers.dart';
import 'daily_goals.dart';

final dailyGoalsProvider = StreamProvider.autoDispose<DailyGoals>(
  (ref) => ref
      .watch(settingsRepositoryProvider)
      .watchPrefix(DailyGoals.prefix)
      .map(DailyGoals.fromMap),
);

final _todayFocusSessionsProvider =
    StreamProvider.autoDispose<List<PomodoroSession>>((ref) {
      final today = ref.watch(todayProvider);
      return ref
          .watch(pomodoroRepositoryProvider)
          .watchSessionsBetween(today, addDays(today, 1));
    });

final _todayReviewLogsProvider = StreamProvider.autoDispose<List<ReviewLog>>((
  ref,
) {
  final today = ref.watch(todayProvider);
  return ref.watch(cardsRepositoryProvider).watchReviewLogsSince(today);
});

/// Progresso ao vivo das metas diárias de foco e revisões no dia atual.
final todayGoalsProgressProvider = Provider.autoDispose<DailyGoalsProgress>((
  ref,
) {
  final goals = ref.watch(dailyGoalsProvider).value ?? const DailyGoals();
  if (!goals.hasAny) {
    return const DailyGoalsProgress(
      focus: GoalProgress(current: 0, target: 0),
      reviews: GoalProgress(current: 0, target: 0),
    );
  }
  final today = ref.watch(todayProvider);
  final now = ref.read(clockProvider)();
  final sessions =
      ref.watch(_todayFocusSessionsProvider).value ?? const <PomodoroSession>[];
  final logs = ref.watch(_todayReviewLogsProvider).value ?? const <ReviewLog>[];
  return computeDailyGoalsProgress(
    goals: goals,
    sessions: sessions,
    reviewLogs: logs,
    today: today,
    now: now,
  );
});
