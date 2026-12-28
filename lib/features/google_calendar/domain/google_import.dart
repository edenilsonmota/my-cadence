/// Transforma um evento do Google num rascunho de tarefa. Puro.
library;

import '../../../core/dates.dart';
import '../../../core/recurrence.dart';
import '../../tasks/task_draft.dart';
import 'google_event.dart';

/// A repetição do Google na forma que o app entende, ou `null` quando ele não
/// tem uma igual (todo ano, "última sexta do mês"…).
///
/// [occurrence] é a ocorrência escolhida: a regra precisa combinar com ela na
/// hora local (um evento criado em outro fuso pode cair em outro dia). Uma
/// série que já acabou também não vira rotina.
RecurrenceRule? importableRule(
  GoogleSeries series,
  GoogleEvent occurrence, {
  required DateTime today,
}) {
  final rules = [
    for (final line in series.recurrence)
      if (line.toUpperCase().startsWith('RRULE:')) line.substring(6),
  ];
  if (rules.length != 1) return null;
  // Com datas avulsas a mais, a regra sozinha não conta a história toda.
  if (series.recurrence.any((l) => l.toUpperCase().startsWith('RDATE'))) {
    return null;
  }
  if (!isSameDay(occurrence.start, _lastMoment(occurrence))) return null;

  int? count;
  final parts = <String>[];
  var monthly = false, hasMonthDay = false, sundayWeek = false;
  for (final part in rules.single.toUpperCase().split(';')) {
    if (part.startsWith('COUNT=')) {
      count = int.tryParse(part.substring(6));
      if (count == null) return null;
    } else if (part.startsWith('WKST=')) {
      sundayWeek = part != 'WKST=MO';
    } else {
      if (part == 'FREQ=MONTHLY') monthly = true;
      if (part.startsWith('BYMONTHDAY=')) hasMonthDay = true;
      parts.add(part);
    }
  }
  if (monthly && !hasMonthDay) parts.add('BYMONTHDAY=${series.start.day}');
  final rule = RecurrenceRule.tryParse(parts.join(';'));
  if (rule == null) return null;
  // "A cada 2 semanas" com domingo e mais dias depende de onde a semana
  // começa; aqui ela começa na segunda.
  if (sundayWeek &&
      rule.interval > 1 &&
      rule.weekdays.length > 1 &&
      rule.weekdays.contains(DateTime.sunday)) {
    return null;
  }

  final fits = switch (rule.frequency) {
    Frequency.daily => true,
    Frequency.weekly =>
      rule.weekdays.isEmpty || rule.weekdays.contains(occurrence.start.weekday),
    Frequency.monthly => rule.monthDay == occurrence.start.day,
  };
  if (!fits) return null;
  RecurrenceRule? alive(RecurrenceRule r) =>
      firstFrom(r, occurrence.start, today) == null ? null : r;
  if (count == null) return alive(rule);

  // "10 vezes" vira a data da última.
  DateTime? last = series.start;
  for (var i = 1; i < count && last != null; i++) {
    last = rule.next(last);
  }
  return last == null ? null : alive(rule.copyWith(until: startOfDay(last)));
}

/// Último instante do evento: o último dia, no de dia inteiro; 23:59, no que
/// termina à meia-noite.
DateTime _lastMoment(GoogleEvent e) {
  if (e.allDay) return addDays(e.end, -1);
  final midnight = e.end == startOfDay(e.end) && e.end.isAfter(e.start);
  return midnight ? e.end.subtract(const Duration(minutes: 1)) : e.end;
}

/// Primeira ocorrência da série a partir de [today], ou `null` se já acabou.
DateTime? firstFrom(RecurrenceRule rule, DateTime start, DateTime today) {
  DateTime? current = start;
  while (current != null && startOfDay(current).isBefore(today)) {
    current = rule.next(current);
  }
  final until = rule.until;
  if (current != null && until != null && startOfDay(current).isAfter(until)) {
    return null;
  }
  return current;
}

/// Rascunho pronto para conferir e criar. Com [rule], vira rotina a partir de
/// [today]; sem ela, só a data de [event].
TaskDraft draftFromEvent(
  GoogleEvent event, {
  required DateTime today,
  required String untitled,
  required String locationLabel,
  RecurrenceRule? rule,
}) {
  final start = rule == null
      ? event.start
      : firstFrom(rule, event.start, today) ?? event.start;
  final day = startOfDay(start);
  final last = _lastMoment(event);
  final oneDay = isSameDay(event.start, last);
  ClockTime clock(DateTime t) => (hour: t.hour, minute: t.minute);
  final hasEnd = !event.allDay && event.end.isAfter(event.start);
  final location = event.location?.trim() ?? '';
  final description = plainText(event.description ?? '');

  final draft = TaskDraft(
    title: event.title.isEmpty ? untitled : event.title,
    notes: [
      if (location.isNotEmpty) '$locationLabel: $location',
      if (description.isNotEmpty) description,
    ].join('\n\n'),
    allDay: event.allDay,
    startDate: rule != null || (oneDay && !hasEnd) ? null : day,
    startTime: hasEnd ? clock(event.start) : null,
    dueDate: rule != null || oneDay ? day : startOfDay(last),
    dueTime: event.allDay ? null : clock(last),
    repeat: switch (rule?.frequency) {
      null => Repeat.nenhuma,
      Frequency.daily => Repeat.diaria,
      Frequency.weekly => Repeat.semanal,
      Frequency.monthly => Repeat.mensal,
    },
    interval: rule?.interval ?? 1,
    weekdays: {...?rule?.weekdays},
    monthDay: rule?.monthDay,
    until: rule?.until,
    importedEvent: (
      key: rule == null ? event.id : event.seriesId ?? event.id,
      from: startOfDay(rule == null ? event.start : start),
    ),
  );
  return draft..suggestReminder();
}

/// A descrição do Google vem em HTML simples.
String plainText(String html) => html
    .replaceAll(
      RegExp(r'<br\s*/?>|</p>|</div>|</li>', caseSensitive: false),
      '\n',
    )
    .replaceAll(RegExp('<[^>]*>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();
