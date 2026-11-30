import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/core/dates.dart';

final now = DateTime(2026, 11, 23, 10); // segunda-feira

void main() {
  test('formatDate omite o ano corrente', () {
    expect(formatDate(DateTime(2026, 11, 24), now), 'ter, 24 nov');
    expect(formatDate(DateTime(2027, 1, 3), now), 'dom, 3 jan 2027');
  });

  test('formatRelative usa hoje, amanhã e ontem', () {
    expect(formatRelative(DateTime(2026, 11, 23, 23, 59), now), 'Hoje');
    expect(formatRelative(DateTime(2026, 11, 24), now), 'Amanhã');
    expect(formatRelative(DateTime(2026, 11, 22), now), 'Ontem');
    expect(formatRelative(DateTime(2026, 11, 20), now), 'sex, 20 nov');
    expect(
      formatRelative(DateTime(2026, 11, 23, 14, 5), now, withTime: true),
      'Hoje, 14:05',
    );
  });

  test('addDays vira mês e ano mantendo a hora', () {
    expect(addDays(DateTime(2026, 12, 31, 8), 1), DateTime(2027, 1, 1, 8));
    expect(addDays(DateTime(2026, 3, 1, 8), -1), DateTime(2026, 2, 28, 8));
  });

  test('formatTaskSchedule exibe intervalo início – fim quando há hora', () {
    expect(
      formatTaskSchedule(
        startAt: DateTime(2026, 11, 23, 9),
        dueAt: DateTime(2026, 11, 23, 10, 30),
        hasTime: true,
        today: now,
      ),
      'Hoje, 09:00 – 10:30',
    );
    expect(
      formatTaskSchedule(
        startAt: DateTime(2026, 11, 24, 8),
        dueAt: DateTime(2026, 11, 24, 9),
        hasTime: true,
        today: now,
        lang: 'en',
      ),
      'Tomorrow, 08:00 – 09:00',
    );
    expect(
      formatTaskSchedule(
        startAt: DateTime(2026, 11, 23, 9),
        dueAt: DateTime(2026, 11, 24, 18),
        hasTime: true,
        today: now,
      ),
      'Hoje, 09:00 – Amanhã, 18:00',
    );
    expect(
      formatTaskSchedule(
        startAt: DateTime(2026, 11, 23, 9),
        dueAt: DateTime(2026, 11, 23, 9),
        hasTime: true,
        today: now,
      ),
      'Hoje, 09:00',
    );
    expect(
      formatTaskSchedule(
        startAt: null,
        dueAt: DateTime(2026, 11, 23, 14, 5),
        hasTime: true,
        today: now,
      ),
      'Hoje, 14:05',
    );
    expect(
      formatTaskSchedule(
        startAt: DateTime(2026, 11, 23, 9),
        dueAt: DateTime(2026, 11, 23, 10),
        hasTime: false,
        today: now,
      ),
      'Hoje',
    );
    expect(
      formatTaskSchedule(
        startAt: null,
        dueAt: null,
        hasTime: false,
        today: now,
      ),
      isNull,
    );
  });
}
