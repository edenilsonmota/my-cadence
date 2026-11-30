/// Metas diárias opcionais de foco e revisões de flashcards (puro, sem Flutter).
library;

import '../../core/dates.dart';
import '../../data/db/database.dart';
import 'stats_logic.dart';

/// Configuração das metas diárias guardada na tabela `settings`.
/// Valor `0` desativa a meta correspondente.
class DailyGoals {
  const DailyGoals({this.focusMinutes = 0, this.reviews = 0});

  factory DailyGoals.fromMap(Map<String, String> map) {
    final focus = int.tryParse(map[keyFocusMinutes] ?? '') ?? 0;
    final reviews = int.tryParse(map[keyReviews] ?? '') ?? 0;
    return DailyGoals(
      focusMinutes: focus.clamp(0, maxFocusMinutes),
      reviews: reviews.clamp(0, maxReviews),
    );
  }

  static const prefix = 'goals.';
  static const keyFocusMinutes = 'goals.focoMinutos';
  static const keyReviews = 'goals.revisoesDia';
  static const maxFocusMinutes = 720;
  static const maxReviews = 500;

  final int focusMinutes;
  final int reviews;

  bool get hasFocus => focusMinutes > 0;
  bool get hasReviews => reviews > 0;
  bool get hasAny => hasFocus || hasReviews;
}

/// Progresso de uma meta individual no dia.
class GoalProgress {
  const GoalProgress({required this.current, required this.target});

  final int current;
  final int target;

  bool get active => target > 0;
  bool get reached => target > 0 && current >= target;
  double get fraction => target <= 0 ? 0 : (current / target).clamp(0.0, 1.0);
}

/// Estado agregado das metas no dia atual.
class DailyGoalsProgress {
  const DailyGoalsProgress({required this.focus, required this.reviews});

  final GoalProgress focus;
  final GoalProgress reviews;

  bool get hasAny => focus.active || reviews.active;
}

/// Calcula o progresso do dia [today] a partir das sessões de foco e logs de
/// revisão.
DailyGoalsProgress computeDailyGoalsProgress({
  required DailyGoals goals,
  required Iterable<PomodoroSession> sessions,
  required Iterable<ReviewLog> reviewLogs,
  required DateTime today,
  required DateTime now,
}) {
  final dayStart = startOfDay(today);
  final dayEnd = addDays(dayStart, 1);
  final focusMins = focusBetween(sessions, dayStart, dayEnd, now).inMinutes;
  var reviewsCount = 0;
  for (final log in reviewLogs) {
    if (!log.reviewedAt.isBefore(dayStart) && log.reviewedAt.isBefore(dayEnd)) {
      reviewsCount++;
    }
  }
  return DailyGoalsProgress(
    focus: GoalProgress(current: focusMins, target: goals.focusMinutes),
    reviews: GoalProgress(current: reviewsCount, target: goals.reviews),
  );
}
