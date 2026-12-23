/// Frases e rótulos do rascunho da tarefa (folha de criar e editar). Puro,
/// sem widgets.
library;

import '../../core/dates.dart';
import '../../core/recurrence.dart';
import '../../l10n/generated/app_localizations.dart';
import 'task_draft.dart';

String clockLabel(ClockTime t) => '${two(t.hour)}:${two(t.minute)}';

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "Hoje, 15:00". Curto, usa só o dia da semana na próxima semana ("seg").
String draftWhenLabel(
  TaskDraft d,
  DateTime today, {
  String lang = 'pt',
  bool short = false,
}) {
  final day = d.day!;
  final ahead = startOfDay(day).difference(startOfDay(today)).inDays;
  final label = short && ahead > 1 && ahead < 7
      ? weekdaysShortFor(lang)[day.weekday - 1]
      : formatRelative(day, today, lang: lang);
  return d.allDay ? label : '$label, ${clockLabel(d.begin)}';
}

/// "Todo dia", "Dias úteis", "Seg, qua e sex", "A cada 2 semanas: seg".
String draftRepeatLabel(
  TaskDraft d,
  AppLocalizations l10n, {
  String lang = 'pt',
}) {
  switch (d.repeat) {
    case Repeat.nenhuma:
      return l10n.repeatNo;
    case Repeat.semanal when d.interval == 1:
      final days = d.shownWeekdays.toList()..sort();
      if (days.length == 5 && days.last == DateTime.friday) {
        return l10n.repeatWorkdays;
      }
      final names = weekdaysShortFor(lang);
      return _capitalize(joinList([for (final w in days) names[w - 1]], lang));
    case Repeat.diaria || Repeat.semanal:
      return RecurrenceRule(
        frequency: d.repeat == Repeat.diaria
            ? Frequency.daily
            : Frequency.weekly,
        interval: d.interval,
        weekdays: d.weekdays,
      ).describe(lang: lang);
  }
}

/// "Amanhã às 15:00.", "Hoje, das 15:00 às 16:00." ou "Todo dia às 07:00."
String draftWhenSentence(
  TaskDraft d,
  DateTime today,
  AppLocalizations l10n, {
  String lang = 'pt',
}) {
  final day = d.day;
  if (day == null) return l10n.whenNoDateSentence;
  final when = d.repeats
      ? draftRepeatLabel(d, l10n, lang: lang)
      : _capitalize(formatRelative(day, today, lang: lang));
  if (d.allDay) return l10n.whenAllDaySentence(when);
  final begin = clockLabel(d.begin);
  final end = d.end;
  return end == null || d.spansDays
      ? l10n.whenAtSentence(when, begin)
      : l10n.whenFromToSentence(when, begin, clockLabel(end));
}

/// "Próximas: seg 21/12, qua 23/12, sex 25/12, às 15:00."
String draftUpcomingSentence(
  TaskDraft d,
  DateTime today,
  AppLocalizations l10n, {
  String lang = 'pt',
}) {
  if (!d.repeats) return l10n.repeatOnce;
  final names = weekdaysShortFor(lang);
  final dates = [
    for (final date in d.upcoming(today))
      lang == 'en'
          ? '${names[date.weekday - 1]} ${date.month}/${date.day}'
          : '${names[date.weekday - 1]} ${date.day}/${date.month}',
  ].join(', ');
  return d.allDay
      ? l10n.repeatUpcoming(dates)
      : l10n.repeatUpcomingAt(dates, clockLabel(d.begin));
}

/// Hora em que o aviso toca: "14:45" ou, em outro dia, "dom, 15:00". A mais
/// de uma semana, com a data.
String reminderTimeLabel(DateTime time, DateTime base, {String lang = 'pt'}) {
  if (isSameDay(time, base)) return formatTime(time);
  final days = startOfDay(base).difference(startOfDay(time)).inDays;
  final day = days < 7
      ? weekdaysShortFor(lang)[time.weekday - 1]
      : formatDate(time, base, lang: lang);
  return '$day, ${formatTime(time)}';
}

/// "Avisos: dom, 15:00 e seg, 14:45."
String draftRemindersSentence(
  TaskDraft d,
  DateTime today,
  AppLocalizations l10n, {
  required int allDayHour,
  String lang = 'pt',
}) {
  final times = draftReminderTimes(d.toFields(today), allDayHour: allDayHour);
  if (times.isEmpty) return l10n.remindersNoneSentence;
  final names = weekdaysShortFor(lang);
  final text = joinList([
    for (final t in times) '${names[t.weekday - 1]} ${formatTime(t)}',
  ], lang);
  return d.repeats
      ? l10n.remindersPreviewFirst(text)
      : l10n.remindersPreview(text);
}
