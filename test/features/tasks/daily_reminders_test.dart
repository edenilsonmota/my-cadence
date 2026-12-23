import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/core/notification_id.dart';
import 'package:my_cadence/core/notifications.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/features/tasks/daily_reminders.dart';

import '../../helpers/fake_scheduler.dart';
import 'fixtures.dart';

void main() {
  final now = DateTime(2026, 11, 23, 10);

  group('DailyReminderSettings', () {
    test('parseia defaults e ignora horas inválidas', () {
      final defaults = DailyReminderSettings.fromMap(const {});
      expect(defaults.summaryEnabled, isFalse);
      expect(defaults.summaryHour, 8);

      final custom = DailyReminderSettings.fromMap(const {
        DailyReminderSettings.keySummaryEnabled: 'true',
        DailyReminderSettings.keySummaryHour: '99',
      });
      expect(custom.summaryEnabled, isTrue);
      expect(custom.summaryHour, 8);
    });
  });

  group('dailySummaryAlarm', () {
    test('conta tarefas de hoje e atrasadas e omite se ambas forem zero', () {
      final none = dailySummaryAlarm(
        settings: const DailyReminderSettings(
          summaryEnabled: true,
          summaryHour: 12,
        ),
        tasks: [
          makeTask('fut', dueAt: DateTime(2026, 11, 26)),
          makeTask(
            'feita',
            dueAt: DateTime(2026, 11, 23),
            status: TaskStatus.feita,
          ),
        ],
        now: now,
      );
      expect(none, isNull);

      final alarm = dailySummaryAlarm(
        settings: const DailyReminderSettings(
          summaryEnabled: true,
          summaryHour: 12,
        ),
        tasks: [
          makeTask('atrasada', dueAt: DateTime(2026, 11, 20)),
          makeTask('hoje1', dueAt: DateTime(2026, 11, 23)),
          makeTask('hoje2', dueAt: DateTime(2026, 11, 23, 16), hasTime: true),
        ],
        now: now,
      )!;
      expect(alarm.id, dailySummaryNotificationId);
      expect(alarm.time, DateTime(2026, 11, 23, 12));
      expect(alarm.title, 'Resumo do dia');
      expect(alarm.body, '2 para hoje · 1 atrasada');
      expect(alarm.payload, dailySummaryPayload);
    });
  });

  group('DailyReminderSync', () {
    test('reagenda ao ligar/mudar dados e cancela quando zera', () async {
      final scheduler = FakeScheduler();
      final sync = DailyReminderSync(scheduler, clock: () => now);

      await sync.update(
        settings: const DailyReminderSettings(
          summaryEnabled: true,
          summaryHour: 12,
        ),
        tasks: [makeTask('t1', dueAt: DateTime(2026, 11, 23))],
      );
      expect(
        scheduler.pending.keys,
        unorderedEquals([dailySummaryNotificationId]),
      );

      // Conclui a tarefa → aviso cancelado.
      await sync.update(
        tasks: [
          makeTask(
            't1',
            dueAt: DateTime(2026, 11, 23),
            status: TaskStatus.feita,
          ),
        ],
      );
      expect(scheduler.pending, isEmpty);
    });
  });
}
