import '../../app/l10n/l10n.dart';
import '../../core/dates.dart';
import '../tasks/hub/hub_stats.dart' show formatDuration;
import 'insights.dart';
import 'stats_logic.dart';

/// "na semana passada", "no mês passado".
String previousPeriodName(AppLocalizations l10n, StatsPeriod period) =>
    switch (period) {
      StatsPeriod.semana => l10n.statsPreviousWeek,
      StatsPeriod.mes => l10n.statsPreviousMonth,
      StatsPeriod.semestre => l10n.statsPreviousHalfYear,
    };

/// A duração sem quebra de linha no meio ("6 h 32 min").
String _time(Duration d) => formatDuration(d).replaceAll(' ', '\u00a0');

/// A frase de uma observação. Algumas têm duas versões, que se alternam por
/// dia.
String insightText(
  Insight insight, {
  required AppLocalizations l10n,
  required String lang,
  required StatsPeriod period,
  required DateTime today,
  required String Function(String tagId) tagName,
}) {
  final previous = previousPeriodName(l10n, period);
  final even = today.day.isEven;
  switch (insight) {
    case FocusPace(:final total, before: null):
      return l10n.insightFocusOnly(_time(total));
    case FocusPace(:final total) when !isRelevantDiff(insight):
      return l10n.insightFocusSame(_time(total), previous);
    case FocusPace(:final total, :final diff):
      final say = switch ((diff > Duration.zero, even)) {
        (true, true) => l10n.insightFocusUpA,
        (true, false) => l10n.insightFocusUpB,
        (false, true) => l10n.insightFocusDownA,
        (false, false) => l10n.insightFocusDownB,
      };
      return say(_time(total), _time(diff.abs()), previous);
    case DonePace(:final count, :final before):
      final diff = count - (before ?? count);
      if (diff == 0) return l10n.insightDoneOnly(count);
      return diff > 0
          ? l10n.insightDoneUp(count, diff, previous)
          : l10n.insightDoneDown(count, -diff, previous);
    case LeadTag(:final tagId, :final total, :final overtaken?):
      return l10n.insightLeadChanged(
        tagName(tagId),
        tagName(overtaken),
        _time(total),
      );
    case LeadTag(:final tagId, :final total):
      final say = even ? l10n.insightLeadA : l10n.insightLeadB;
      return say(tagName(tagId), _time(total));
    case TagChange(up: true, :final tagId, :final total, :final before):
      return l10n.insightTagUp(tagName(tagId), _time(total - before), previous);
    case TagChange(:final tagId, :final total, :final before):
      return total.inMinutes == 0
          ? l10n.insightTagGone(tagName(tagId), _time(before), previous)
          : l10n.insightTagDown(tagName(tagId), _time(before), _time(total));
    case Projection(:final total, :final before):
      return l10n.insightProjection(
        period == StatsPeriod.semana ? l10n.insightWeek : l10n.insightMonth,
        _time(total),
        _time(before),
        previous,
      );
    case TodayGoal(:final left):
      return left == Duration.zero
          ? l10n.insightGoalDone
          : l10n.insightGoalLeft(_time(left));
    case EstimateBias(:final percent, tagId: null):
      return percent > 0
          ? l10n.insightEstimateOver(percent)
          : l10n.insightEstimateUnder(-percent);
    case EstimateBias(:final percent, :final tagId?):
      return percent > 0
          ? l10n.insightEstimateOverTag(tagName(tagId), percent)
          : l10n.insightEstimateUnderTag(tagName(tagId), -percent);
    case RoutinePerfect(:final task, :final count):
      return l10n.insightRoutinePerfect(task.title, count);
    case RoutineMissed(:final task, :final missed, :final total):
      return l10n.insightRoutineMissed(task.title, missed, total);
    case RoutineWeekday(:final task, :final weekday):
      // 1º de janeiro de 2024 foi uma segunda.
      return l10n.insightRoutineWeekday(task.title, switch (weekdayName(
        DateTime(2024, 1, weekday),
        lang: lang,
      )) {
        final name when lang == 'en' => name,
        final name => name.toLowerCase(),
      });
    case FocusDayPart(:final part, :final percent):
      return l10n.insightDayPart(part.name, percent);
    case MissedTotal(:final missed, :final total):
      return l10n.insightMissedTotal(missed, total);
    case MissedTags(:final tags):
      return l10n.insightMissedTags(
        [
          for (final t in tags)
            '${tagName(t.tagId)} (${l10n.statsRoutineOf(t.missed, t.total).replaceAll(' ', '\u00a0')})',
        ].join(', '),
      );
    case MissedTasks(:final tasks):
      final names = tasks.take(3).map((t) => t.title).join(', ');
      return tasks.length > 3
          ? l10n.insightMissedTasksMore(names, tasks.length - 3)
          : l10n.insightMissedTasks(names);
    case LongOverdue(:final count):
      return l10n.insightOverdue(count);
  }
}
