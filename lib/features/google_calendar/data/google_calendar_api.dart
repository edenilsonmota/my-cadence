import 'dart:async';
import 'dart:io';

import 'package:googleapis/calendar/v3.dart' as gcal;
import 'package:googleapis_auth/googleapis_auth.dart'
    show AccessDeniedException;
import 'package:http/http.dart' as http;

import '../../sync/data/google_account.dart';
import '../domain/google_event.dart';

/// Por que os eventos não vieram.
enum GoogleCalendarProblem {
  offline,

  /// Falta autorizar (ou a autorização foi retirada).
  unauthorized,

  /// A API do Google Agenda não está ativada no projeto do Google Cloud.
  notEnabled,
  other,
}

class GoogleCalendarException implements Exception {
  const GoogleCalendarException(this.problem, [this.cause]);

  final GoogleCalendarProblem problem;
  final Object? cause;

  @override
  String toString() => 'GoogleCalendarException(${problem.name}, $cause)';
}

/// Leitura do Google Agenda. Só existem leituras aqui, e a permissão pedida
/// também é só de leitura: o app não consegue alterar nada lá.
abstract interface class GoogleCalendarApi {
  Future<List<GoogleCalendarInfo>> calendars();

  /// Eventos que tocam `[from, to)`, com as repetições já abertas.
  Future<List<GoogleEvent>> events(
    String calendarId,
    DateTime from,
    DateTime to,
  );

  Future<GoogleSeries> series(String calendarId, String seriesId);
}

class HttpGoogleCalendarApi implements GoogleCalendarApi {
  HttpGoogleCalendarApi({
    required this.client,
    required this.onUnauthorized,
    this.timeout = const Duration(seconds: 30),
  });

  /// Cliente novo a cada operação (o token do Google vale uma hora).
  final Future<http.Client> Function() client;
  final Future<void> Function() onUnauthorized;
  final Duration timeout;

  Future<T> _run<T>(Future<T> Function(gcal.CalendarApi api) call) async {
    for (var attempt = 0; ; attempt++) {
      http.Client? connection;
      try {
        connection = await client().timeout(timeout);
        return await call(gcal.CalendarApi(connection));
      } on AccountAuthException catch (e) {
        throw GoogleCalendarException(GoogleCalendarProblem.unauthorized, e);
      } on IOException catch (e) {
        throw GoogleCalendarException(GoogleCalendarProblem.offline, e);
      } on http.ClientException catch (e) {
        throw GoogleCalendarException(GoogleCalendarProblem.offline, e);
      } on TimeoutException catch (e) {
        throw GoogleCalendarException(GoogleCalendarProblem.offline, e);
      } on AccessDeniedException catch (e) {
        // Token vencido ou sem esta permissão.
        if (attempt == 0) {
          await onUnauthorized();
          continue;
        }
        throw GoogleCalendarException(GoogleCalendarProblem.unauthorized, e);
      } on gcal.DetailedApiRequestError catch (e) {
        if (e.status == 401 && attempt == 0) {
          await onUnauthorized();
          continue;
        }
        throw GoogleCalendarException(_problemOf(e), e);
      } finally {
        connection?.close();
      }
    }
  }

  static GoogleCalendarProblem _problemOf(gcal.DetailedApiRequestError e) {
    if (e.status == 401) return GoogleCalendarProblem.unauthorized;
    if (e.status != 403) return GoogleCalendarProblem.other;
    final reasons = [for (final d in e.errors) d.reason];
    if (reasons.contains('accessNotConfigured')) {
      return GoogleCalendarProblem.notEnabled;
    }
    return reasons.any((r) => r != null && r.contains('LimitExceeded'))
        ? GoogleCalendarProblem.other
        : GoogleCalendarProblem.unauthorized;
  }

  @override
  Future<List<GoogleCalendarInfo>> calendars() => _run((api) async {
    final result = <GoogleCalendarInfo>[];
    String? page;
    do {
      final list = await api.calendarList
          .list(pageToken: page, maxResults: 250)
          .timeout(timeout);
      for (final c in list.items ?? const <gcal.CalendarListEntry>[]) {
        if (c.id case final id? when c.deleted != true) {
          result.add(
            GoogleCalendarInfo(
              id: id,
              name: c.summaryOverride ?? c.summary ?? id,
              rgb: int.tryParse(
                (c.backgroundColor ?? '').replaceFirst('#', ''),
                radix: 16,
              ),
              primary: c.primary ?? false,
              selected: c.selected ?? false,
            ),
          );
        }
      }
      page = list.nextPageToken;
    } while (page != null);
    // A principal primeiro, depois por nome.
    return result..sort((a, b) {
      if (a.primary != b.primary) return a.primary ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  });

  @override
  Future<List<GoogleEvent>> events(
    String calendarId,
    DateTime from,
    DateTime to,
  ) => _run((api) async {
    final result = <GoogleEvent>[];
    String? page;
    do {
      final list = await api.events
          .list(
            calendarId,
            singleEvents: true,
            timeMin: from.toUtc(),
            timeMax: to.toUtc(),
            maxResults: 2500,
            pageToken: page,
          )
          .timeout(timeout);
      for (final e in list.items ?? const <gcal.Event>[]) {
        if (_event(calendarId, e) case final event?) result.add(event);
      }
      page = list.nextPageToken;
    } while (page != null);
    return result;
  });

  static GoogleEvent? _event(String calendarId, gcal.Event e) {
    final id = e.id;
    final start = _time(e.start), end = _time(e.end);
    if (id == null || start == null || end == null) return null;
    if (e.status == 'cancelled' || e.eventType == 'workingLocation') {
      return null;
    }
    final declined = (e.attendees ?? const []).any(
      (a) => (a.self ?? false) && a.responseStatus == 'declined',
    );
    if (declined) return null;
    return GoogleEvent(
      id: id,
      calendarId: calendarId,
      title: (e.summary ?? '').trim(),
      start: start,
      end: end,
      allDay: e.start?.date != null,
      seriesId: e.recurringEventId,
      location: e.location,
      description: e.description,
    );
  }

  static DateTime? _time(gcal.EventDateTime? t) {
    if (t?.date case final d?) return DateTime(d.year, d.month, d.day);
    return t?.dateTime?.toLocal();
  }

  @override
  Future<GoogleSeries> series(String calendarId, String seriesId) =>
      _run((api) async {
        final e = await api.events.get(calendarId, seriesId).timeout(timeout);
        final start = _time(e.start);
        if (start == null) {
          throw const GoogleCalendarException(GoogleCalendarProblem.other);
        }
        return GoogleSeries(start: start, recurrence: e.recurrence ?? const []);
      });
}
