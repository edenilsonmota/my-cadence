import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_cadence/features/google_calendar/data/google_calendar_api.dart';
import 'package:my_cadence/features/sync/data/google_account.dart';

void main() {
  var refreshed = 0;
  final requests = <http.Request>[];

  HttpGoogleCalendarApi api(http.Response Function(http.Request r) answer) {
    refreshed = 0;
    requests.clear();
    return HttpGoogleCalendarApi(
      client: () async => MockClient((r) async {
        requests.add(r);
        return answer(r);
      }),
      onUnauthorized: () async => refreshed++,
    );
  }

  http.Response json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  Matcher fails(GoogleCalendarProblem problem) => throwsA(
    isA<GoogleCalendarException>().having((e) => e.problem, 'problem', problem),
  );

  test(
    'lê os eventos de todas as páginas, sem recusados nem cancelados',
    () async {
      final events = await api((r) {
        if (r.url.queryParameters['pageToken'] == null) {
          return json({
            'nextPageToken': 'p2',
            'items': [
              {
                'id': 'a',
                'summary': 'Reunião',
                'recurringEventId': 's1',
                'start': {'dateTime': '2026-11-23T17:00:00Z'},
                'end': {'dateTime': '2026-11-23T18:00:00Z'},
              },
              {
                'id': 'b',
                'summary': 'Recusado',
                'start': {'dateTime': '2026-11-23T17:00:00Z'},
                'end': {'dateTime': '2026-11-23T18:00:00Z'},
                'attendees': [
                  {'self': true, 'responseStatus': 'declined'},
                ],
              },
              {'id': 'c', 'status': 'cancelled'},
            ],
          });
        }
        return json({
          'items': [
            {
              'id': 'd',
              'start': {'date': '2026-12-25'},
              'end': {'date': '2026-12-26'},
            },
          ],
        });
      }).events('c1', DateTime(2026), DateTime(2027));

      expect([for (final e in events) e.id], ['a', 'd']);
      expect(events.first.start, DateTime.utc(2026, 11, 23, 17).toLocal());
      expect(events.first.seriesId, 's1');
      expect(events.last.allDay, isTrue);
      expect(events.last.start, DateTime(2026, 12, 25));
      expect(events.last.title, '');
      expect(requests.first.url.queryParameters['singleEvents'], 'true');
      // Só leitura: nunca nada além de GET.
      expect({for (final r in requests) r.method}, {'GET'});
    },
  );

  test('agendas: a principal primeiro, com o nome dado pela pessoa', () async {
    final list = await api(
      (_) => json({
        'items': [
          {'id': 'f', 'summary': 'Feriados', 'backgroundColor': '#0b8043'},
          {
            'id': 'eu',
            'summary': 'eu@exemplo.com',
            'summaryOverride': 'Pessoal',
            'primary': true,
            'selected': true,
          },
        ],
      }),
    ).calendars();
    expect([for (final c in list) c.name], ['Pessoal', 'Feriados']);
    expect(list.last.rgb, 0x0b8043);
    expect([for (final c in list) c.selected], [true, false]);
  });

  test('401: descarta o token e tenta mais uma vez', () async {
    final google = api(
      (_) => refreshed == 0
          ? json({
              'error': {'code': 401, 'message': 'x'},
            }, 401)
          : json({'items': <Object>[]}),
    );
    expect(await google.calendars(), isEmpty);
    expect(refreshed, 1);
  });

  test('cada falha vira um motivo claro', () async {
    http.Response error(int status, String reason) => json({
      'error': {
        'code': status,
        'message': reason,
        'errors': [
          {'reason': reason},
        ],
      },
    }, status);
    await expectLater(
      api((_) => error(403, 'accessNotConfigured')).calendars(),
      fails(GoogleCalendarProblem.notEnabled),
    );
    await expectLater(
      api((_) => error(403, 'insufficientPermissions')).calendars(),
      fails(GoogleCalendarProblem.unauthorized),
    );
    await expectLater(
      api((_) => error(500, 'backendError')).calendars(),
      fails(GoogleCalendarProblem.other),
    );
    await expectLater(
      api((_) => throw const SocketException('sem rede')).calendars(),
      fails(GoogleCalendarProblem.offline),
    );
    await expectLater(
      api((_) => throw AccessDeniedException('negado')).calendars(),
      fails(GoogleCalendarProblem.unauthorized),
    );
    final denied = HttpGoogleCalendarApi(
      client: () async => throw const AccountAuthException('falta'),
      onUnauthorized: () async {},
    );
    await expectLater(
      denied.calendars(),
      fails(GoogleCalendarProblem.unauthorized),
    );
  });
}
