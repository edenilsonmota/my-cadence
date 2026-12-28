import 'package:my_cadence/features/google_calendar/data/google_calendar_api.dart';
import 'package:my_cadence/features/google_calendar/data/google_calendar_cache.dart';
import 'package:my_cadence/features/google_calendar/domain/google_event.dart';

/// Google Agenda em memória.
class FakeGoogleCalendarApi implements GoogleCalendarApi {
  FakeGoogleCalendarApi({
    this.list = const [],
    this.items = const [],
    this.rules = const {},
  });

  List<GoogleCalendarInfo> list;
  List<GoogleEvent> items;

  /// Id da série → como ela se repete.
  Map<String, GoogleSeries> rules;

  /// Toda chamada falha assim enquanto não for `null`.
  GoogleCalendarProblem? problem;
  final fetched = <(String, int)>[];

  void _check() {
    if (problem case final p?) throw GoogleCalendarException(p);
  }

  @override
  Future<List<GoogleCalendarInfo>> calendars() async {
    _check();
    return list;
  }

  @override
  Future<List<GoogleEvent>> events(
    String calendarId,
    DateTime from,
    DateTime to,
  ) async {
    _check();
    fetched.add((calendarId, from.year));
    return [
      for (final e in items)
        if (e.calendarId == calendarId && e.touches(from, to)) e,
    ];
  }

  @override
  Future<GoogleSeries> series(String calendarId, String seriesId) async {
    _check();
    return rules[seriesId]!;
  }
}

class MemoryGoogleCalendarCache implements GoogleCalendarCache {
  String? text;

  @override
  Future<GoogleCalendarData?> read() async =>
      text == null ? null : GoogleCalendarData.decode(text!);

  @override
  Future<void> write(GoogleCalendarData data) async => text = data.encode();

  @override
  Future<void> clear() async => text = null;
}
