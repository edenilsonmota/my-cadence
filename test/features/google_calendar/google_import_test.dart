import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/core/recurrence.dart';
import 'package:my_cadence/features/google_calendar/data/google_calendar_cache.dart';
import 'package:my_cadence/features/google_calendar/domain/google_event.dart';
import 'package:my_cadence/features/google_calendar/domain/google_import.dart';
import 'package:my_cadence/features/tasks/task_draft.dart';

final today = DateTime(2026, 11, 23); // segunda

GoogleEvent event(
  DateTime start,
  DateTime end, {
  bool allDay = false,
  String? seriesId,
  String? description,
}) => GoogleEvent(
  id: 'e1',
  calendarId: 'c1',
  title: 'Dentista',
  start: start,
  end: end,
  allDay: allDay,
  seriesId: seriesId,
  location: 'Rua A',
  description: description,
);

TaskDraft draft(GoogleEvent e, {RecurrenceRule? rule}) => draftFromEvent(
  e,
  today: today,
  untitled: 'Ocupado',
  locationLabel: 'Local',
  rule: rule,
);

void main() {
  RecurrenceRule? rule(String text, GoogleEvent e, {DateTime? start}) =>
      importableRule(
        GoogleSeries(start: start ?? e.start, recurrence: ['RRULE:$text']),
        e,
        today: today,
      );

  final monday = event(
    DateTime(2026, 11, 23, 14),
    DateTime(2026, 11, 23, 15),
    seriesId: 's1',
  );

  group('importableRule', () {
    test('diária, semanal e mensal', () {
      expect(rule('FREQ=DAILY', monday)!.toRule(), 'FREQ=DAILY');
      expect(
        rule('FREQ=WEEKLY;WKST=SU;BYDAY=MO,WE', monday)!.toRule(),
        'FREQ=WEEKLY;BYDAY=MO,WE',
      );
      expect(
        rule('FREQ=MONTHLY', monday)!.toRule(),
        'FREQ=MONTHLY;BYMONTHDAY=23',
      );
    });

    test('com número de vezes, vira a data da última', () {
      final r = rule(
        'FREQ=WEEKLY;COUNT=4;BYDAY=MO',
        monday,
        start: DateTime(2026, 11, 9, 14),
      );
      expect(r!.until, DateTime(2026, 11, 30));
    });

    test('o que o app não repete igual volta nulo', () {
      for (final text in [
        'FREQ=YEARLY',
        'FREQ=MONTHLY;BYDAY=-1FR',
        'FREQ=MONTHLY;BYMONTHDAY=-1',
        'FREQ=WEEKLY;INTERVAL=2;WKST=SU;BYDAY=MO,SU',
        // Dia que não bate com a hora local (outro fuso).
        'FREQ=WEEKLY;BYDAY=TU',
      ]) {
        expect(rule(text, monday), isNull, reason: text);
      }
    });

    test('série que já acabou não vira rotina', () {
      final old = event(DateTime(2026, 3, 2, 14), DateTime(2026, 3, 2, 15));
      expect(rule('FREQ=WEEKLY;BYDAY=MO;UNTIL=20260401', old), isNull);
      expect(rule('FREQ=WEEKLY;BYDAY=MO', old), isNotNull);
    });
  });

  group('draftFromEvent', () {
    test('evento único com início e fim', () {
      final f = draft(monday).toFields(today);
      expect(f.title, 'Dentista');
      expect(f.notes, 'Local: Rua A');
      expect((f.startAt, f.dueAt), (monday.start, monday.end));
      expect(f.recurrenceRule, isNull);
      expect(f.reminderOffsets, '0');
      expect(draft(monday).validate(today), isNull);
    });

    test('dia inteiro, de um dia e de vários', () {
      final one = draft(
        event(DateTime(2026, 11, 25), DateTime(2026, 11, 26), allDay: true),
      ).toFields(today);
      expect(one.hasTime, isFalse);
      expect((one.startAt, one.dueAt), (null, DateTime(2026, 11, 25)));
      final many = draft(
        event(DateTime(2026, 11, 25), DateTime(2026, 11, 28), allDay: true),
      ).toFields(today);
      expect(many.startAt, DateTime(2026, 11, 25));
      expect(many.dueAt, DateTime(2026, 11, 27));
    });

    test('termina à meia-noite: fica no mesmo dia', () {
      final d = draft(
        event(DateTime(2026, 11, 25, 22), DateTime(2026, 11, 26)),
      );
      expect(d.spansDays, isFalse);
      expect(d.toFields(today).dueAt, DateTime(2026, 11, 25, 23, 59));
    });

    test('rotina começa da primeira vez a partir de hoje', () {
      final old = event(
        DateTime(2026, 9, 5, 9),
        DateTime(2026, 9, 5, 10),
        seriesId: 's1',
      );
      final d = draft(old, rule: rule('FREQ=MONTHLY', old));
      final f = d.toFields(today);
      expect(
        (f.startAt, f.dueAt),
        (DateTime(2026, 12, 5, 9), DateTime(2026, 12, 5, 10)),
      );
      expect(f.recurrenceRule, 'FREQ=MONTHLY;BYMONTHDAY=5');
      // Os eventos antigos continuam na agenda.
      expect(d.importedEvent, (key: 's1', from: DateTime(2026, 12, 5)));
    });

    test('descrição sem as marcas de HTML', () {
      expect(
        plainText('<b>Levar</b> exames<br>e documento &amp; foto'),
        'Levar exames\ne documento & foto',
      );
    });
  });

  test('eventos no caminho: só os com hora, sem encostar', () {
    final allDay = event(today, DateTime(2026, 11, 24), allDay: true);
    List<GoogleEvent> at(int from, int to) => eventsInTheWay(
      [allDay, monday],
      DateTime(2026, 11, 23, from),
      DateTime(2026, 11, 23, to),
    );
    expect(at(14, 15), [monday]);
    expect(at(13, 14), isEmpty);
    expect(at(15, 16), isEmpty);
  });

  test('o que foi guardado volta igual', () {
    final data = GoogleCalendarData(
      accountId: 'conta',
      calendars: const [
        GoogleCalendarInfo(id: 'c1', name: 'Pessoal', rgb: 0x4285F4),
      ],
      years: {
        2026: GoogleYear(
          fetchedAt: today,
          events: [
            monday,
            event(DateTime(2026, 11, 25), DateTime(2026, 11, 26), allDay: true),
          ],
        ),
      },
    );
    final back = GoogleCalendarData.decode(data.encode());
    expect(back.encode(), data.encode());
    expect(back.years[2026]!.events.last.start, DateTime(2026, 11, 25));
    expect(back.years[2026]!.events.first.start, monday.start);
  });
}
