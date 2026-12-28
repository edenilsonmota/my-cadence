/// Agendas e eventos do Google, como o app os guarda para consulta. Puro.
library;

import '../../../core/dates.dart';

class GoogleCalendarInfo {
  const GoogleCalendarInfo({
    required this.id,
    required this.name,
    this.rgb,
    this.primary = false,
    this.selected = true,
  });

  factory GoogleCalendarInfo.fromJson(Map<String, Object?> json) =>
      GoogleCalendarInfo(
        id: json['id']! as String,
        name: json['name']! as String,
        rgb: json['rgb'] as int?,
        primary: json['primary'] == true,
        selected: json['selected'] != false,
      );

  final String id;
  final String name;

  /// Cor da agenda no Google, sem o canal alfa.
  final int? rgb;
  final bool primary;

  /// Marcada na tela do Google Agenda (é o padrão aqui também).
  final bool selected;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'rgb': rgb,
    'primary': primary,
    'selected': selected,
  };
}

/// Um evento, ou uma ocorrência de um evento que se repete.
class GoogleEvent {
  const GoogleEvent({
    required this.id,
    required this.calendarId,
    required this.title,
    required this.start,
    required this.end,
    required this.allDay,
    this.seriesId,
    this.location,
    this.description,
  });

  factory GoogleEvent.fromJson(Map<String, Object?> json) {
    final allDay = json['allDay'] == true;
    DateTime time(String key) => allDay
        ? DateTime.parse(json[key]! as String)
        : DateTime.fromMillisecondsSinceEpoch(json[key]! as int);
    return GoogleEvent(
      id: json['id']! as String,
      calendarId: json['calendarId']! as String,
      title: json['title']! as String,
      start: time('start'),
      end: time('end'),
      allDay: allDay,
      seriesId: json['seriesId'] as String?,
      location: json['location'] as String?,
      description: json['description'] as String?,
    );
  }

  final String id;
  final String calendarId;

  /// Vazio quando o Google não mostra o título.
  final String title;

  /// Hora local. Dia inteiro: meia-noite do primeiro dia até a meia-noite
  /// seguinte ao último (como em `CalendarEntry`).
  final DateTime start;
  final DateTime end;
  final bool allDay;

  /// Evento que se repete a que esta ocorrência pertence.
  final String? seriesId;
  final String? location;
  final String? description;

  bool get repeats => seriesId != null;

  bool touches(DateTime from, DateTime to) =>
      start.isBefore(to) && (end.isAfter(from) || !start.isBefore(from));

  bool occursOn(DateTime day) {
    final d = startOfDay(day);
    return touches(d, addDays(d, 1));
  }

  /// Dia inteiro vai como data, para não mudar se o fuso do aparelho mudar.
  Map<String, Object?> toJson() {
    Object time(DateTime t) => allDay
        ? '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}'
        : t.millisecondsSinceEpoch;
    return {
      'id': id,
      'calendarId': calendarId,
      'title': title,
      'start': time(start),
      'end': time(end),
      'allDay': allDay,
      'seriesId': seriesId,
      'location': location,
      'description': description,
    };
  }
}

/// A regra de um evento que se repete.
class GoogleSeries {
  const GoogleSeries({required this.start, required this.recurrence});

  /// Início da primeira ocorrência, em hora local.
  final DateTime start;

  /// Linhas `RRULE:`, `EXDATE:`… como o Google devolve.
  final List<String> recurrence;
}

/// Eventos com hora que batem com `[start, end)`, do primeiro ao último. Os
/// de dia inteiro (feriado, aniversário) não ocupam horário.
List<GoogleEvent> eventsInTheWay(
  Iterable<GoogleEvent> events,
  DateTime start,
  DateTime end,
) => [
  for (final e in events)
    if (!e.allDay && e.start.isBefore(end) && e.end.isAfter(start)) e,
]..sort((a, b) => a.start.compareTo(b.start));
