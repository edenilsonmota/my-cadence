import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/features/tasks/reminder_offsets.dart';
import 'package:my_cadence/features/tasks/task_draft.dart';

import 'fixtures.dart';

final now = DateTime(2026, 11, 23, 10, 15);

void main() {
  test('título obrigatório', () {
    expect(TaskDraft().validate(now), 'Informe o título.');
    expect(TaskDraft(title: '  ').validate(now), 'Informe o título.');
    expect(TaskDraft(title: 'Ler').validate(now), isNull);
  });

  test('dia inteiro grava só a data', () {
    final fields = TaskDraft(
      title: 'Ler',
      dueDate: DateTime(2026, 11, 25),
      dueTime: (hour: 14, minute: 0),
    ).toFields(now);
    expect(fields.hasTime, isFalse);
    expect(fields.dueAt, DateTime(2026, 11, 25));
  });

  test('com hora combina data e hora; sem hora escolhida usa 9h', () {
    final fields = TaskDraft(
      title: 'Reunião',
      allDay: false,
      startDate: DateTime(2026, 11, 25),
      dueDate: DateTime(2026, 11, 25),
      dueTime: (hour: 14, minute: 30),
    ).toFields(now);
    expect(fields.hasTime, isTrue);
    expect(fields.startAt, DateTime(2026, 11, 25, 9));
    expect(fields.dueAt, DateTime(2026, 11, 25, 14, 30));
  });

  test('recorrência sem prazo define o prazo como hoje', () {
    final fields = TaskDraft(
      title: 'Correr',
      repeat: Repeat.semanal,
      interval: 2,
      weekdays: {DateTime.monday, DateTime.thursday},
    ).toFields(now);
    expect(fields.dueAt, DateTime(2026, 11, 23));
    expect(fields.recurrenceRule, 'FREQ=WEEKLY;INTERVAL=2;BYDAY=MO,TH');
  });

  test('alarme sem prazo é descartado', () {
    final fields = TaskDraft(
      title: 'Ler',
      reminderMinutesBefore: 10,
    ).toFields(now);
    expect(fields.reminderMinutesBefore, isNull);
  });

  test('alarme com só início com hora é mantido', () {
    final fields = TaskDraft(
      title: 'Aula',
      allDay: false,
      startDate: DateTime(2026, 11, 24),
      startTime: (hour: 8, minute: 0),
      reminderMinutesBefore: 10,
    ).toFields(now);
    expect(fields.reminderMinutesBefore, 10);
  });

  test('início depois do prazo é inválido', () {
    final draft = TaskDraft(
      title: 'Ler',
      startDate: DateTime(2026, 11, 26),
      dueDate: DateTime(2026, 11, 25),
    );
    expect(draft.validate(now), 'O início deve ser antes do prazo.');
  });

  test('fim da repetição antes do prazo é inválido', () {
    final draft = TaskDraft(
      title: 'Ler',
      dueDate: DateTime(2026, 11, 25),
      repeat: Repeat.diaria,
      until: DateTime(2026, 11, 24),
    );
    expect(draft.validate(now), 'A repetição termina antes da primeira vez.');
  });

  test('ida e volta a partir de uma tarefa', () {
    final task =
        makeTask(
          'x',
          title: 'Estudar',
          kind: TaskKind.estudo,
          priority: 2,
          dueAt: DateTime(2026, 11, 25, 18, 45),
          hasTime: true,
        ).copyWith(
          recurrenceRule: const Value('FREQ=DAILY;INTERVAL=2;UNTIL=20261231'),
          reminderMinutesBefore: const Value(15),
          estimatedPomodoros: const Value(3),
        );

    final draft = TaskDraft.fromTask(task, {'tag1'});
    expect(draft.allDay, isFalse);
    expect(draft.dueTime, (hour: 18, minute: 45));
    expect(draft.repeat, Repeat.diaria);
    expect(draft.interval, 2);
    expect(draft.until, DateTime(2026, 12, 31));
    expect(draft.tagIds, {'tag1'});

    final fields = draft.toFields(now);
    final saved = fields.applyTo(task);
    expect(saved.dueAt, task.dueAt);
    expect(saved.hasTime, isTrue);
    expect(saved.recurrenceRule, task.recurrenceRule);
    expect(saved.reminderMinutesBefore, 15);
    expect(saved.estimatedPomodoros, 3);
    expect(saved.kind, TaskKind.estudo);
    expect(saved.priority, 2);
  });

  test('rotina com hora: início é o mesmo dia do prazo', () {
    final fields = TaskDraft(
      title: 'Academia',
      allDay: false,
      repeat: Repeat.diaria,
      startDate: DateTime(2026, 11, 20), // ignorado na rotina
      startTime: (hour: 7, minute: 0),
      dueDate: DateTime(2026, 11, 25),
      dueTime: (hour: 8, minute: 0),
    ).toFields(now);
    expect(fields.startAt, DateTime(2026, 11, 25, 7));
    expect(fields.dueAt, DateTime(2026, 11, 25, 8));
  });

  test('rotina de dia inteiro não tem início', () {
    final fields = TaskDraft(
      title: 'Ler',
      repeat: Repeat.diaria,
      startDate: DateTime(2026, 11, 20),
      dueDate: DateTime(2026, 11, 25),
    ).toFields(now);
    expect(fields.startAt, isNull);
    expect(fields.dueAt, DateTime(2026, 11, 25));
  });

  test('trocar para dia inteiro descarta lembretes em minutos', () {
    final draft = TaskDraft(
      title: 'x',
      allDay: false,
      reminderOffsets: {0, 5, 1440},
    )..setAllDay(true);
    expect(draft.reminderOffsets, {0, 1440});
    draft
      ..reminderOffsets.add(10080)
      ..setAllDay(false);
    expect(draft.reminderOffsets, {0, 1440});
  });

  group('lembrete pronto', () {
    final day = DateTime(2026, 11, 25);

    test('com hora avisa na hora; dia inteiro e sem data, não', () {
      final d = TaskDraft(title: 'x')..setDay(day);
      expect(d.reminderOffsets, isEmpty);
      d.setAllDay(false);
      expect(d.reminderOffsets, {0});
      expect(d.reminderMode, ReminderMode.notificacao);
      d.setAllDay(true);
      expect(d.reminderOffsets, isEmpty);
      d
        ..setAllDay(false)
        ..setDay(null);
      expect(d.reminderOffsets, isEmpty);
    });

    test('o que a pessoa escolheu não é desfeito', () {
      final none = TaskDraft(title: 'x')
        ..setDay(day)
        ..setReminder(null)
        ..setAllDay(false);
      expect(none.reminderOffsets, isEmpty);

      final alarm = TaskDraft(title: 'x')
        ..setDay(day)
        ..setAllDay(false)
        ..setReminder(ReminderMode.alarme)
        ..toggleReminder(0)
        ..toggleReminder(15)
        ..setAllDay(true);
      // 15 min antes não existe no dia inteiro: fica um aviso no dia.
      expect(alarm.reminderOffsets, {0});
      expect(alarm.toFields(now).reminderMode, ReminderMode.alarme);
    });

    test('tarefa salva com hora e sem aviso continua sem', () {
      final saved = makeTask(
        'a',
        dueAt: DateTime(2026, 11, 25, 9),
        hasTime: true,
      );
      final d = TaskDraft.fromTask(saved, {})
        ..setDay(DateTime(2026, 11, 26))
        ..suggestReminder();
      expect(d.reminderOffsets, isEmpty);
    });
  });

  test('prévia dos lembretes: dia inteiro usa a hora do ajuste', () {
    final fields = TaskDraft(
      title: 'Prova',
      dueDate: DateTime(2026, 11, 27),
      reminderOffsets: {0, 1440},
    ).toFields(now);
    expect(draftReminderTimes(fields, allDayHour: 8), [
      DateTime(2026, 11, 26, 8),
      DateTime(2026, 11, 27, 8),
    ]);
  });

  test('prévia dos lembretes: com hora conta do início', () {
    final fields = TaskDraft(
      title: 'Aula',
      allDay: false,
      startDate: DateTime(2026, 11, 25),
      startTime: (hour: 14, minute: 0),
      dueDate: DateTime(2026, 11, 25),
      dueTime: (hour: 16, minute: 0),
      reminderOffsets: {15},
    ).toFields(now);
    expect(draftReminderTimes(fields, allDayHour: 9), [
      DateTime(2026, 11, 25, 13, 45),
    ]);
  });

  test('opções de lembrete por modo incluem as já escolhidas', () {
    expect(reminderChoicesFor(allDay: true), [0, 1440, 2880, 10080]);
    expect(reminderChoicesFor(allDay: false, selected: [45]), [
      0,
      15,
      45,
      60,
      1440,
    ]);
  });

  test('repetir todo mês segue o dia escolhido em Quando', () {
    final d = TaskDraft(title: 'Aluguel', dueDate: DateTime(2026, 11, 30))
      ..setRepeat(Repeat.mensal, today: DateTime(2026, 11, 23));
    expect(d.recurrence!.toRule(), 'FREQ=MONTHLY;BYMONTHDAY=30');
    d.setDay(DateTime(2026, 12, 31));
    expect(d.upcoming(DateTime(2026, 11, 23)), [
      DateTime(2026, 12, 31),
      DateTime(2027, 1, 31),
      DateTime(2027, 2, 28),
    ]);
    // Trocar para "Alguns dias" ou desligar não deixa resto.
    d.toggleWeekday(DateTime.monday, today: DateTime(2026, 11, 23));
    expect(d.recurrence!.toRule(), 'FREQ=WEEKLY;BYDAY=MO');
    d.setRepeat(Repeat.nenhuma, today: DateTime(2026, 11, 23));
    expect(d.recurrence, isNull);
  });

  group('campos da folha', () {
    final monday = DateTime(2026, 11, 23);

    test('mudar o dia leva o início e o fim juntos', () {
      final d = TaskDraft(dueDate: monday)
        ..setAllDay(false)
        ..setBegin((hour: 9, minute: 0))
        ..setEnd((hour: 10, minute: 30))
        ..setDay(DateTime(2026, 11, 25));
      final f = (d..title = 'x').toFields(now);
      expect(f.startAt, DateTime(2026, 11, 25, 9));
      expect(f.dueAt, DateTime(2026, 11, 25, 10, 30));
    });

    test('fim igual ou antes do início vira "sem fim"', () {
      final d = TaskDraft(dueDate: monday)
        ..setAllDay(false)
        ..setBegin((hour: 9, minute: 0))
        ..setEnd((hour: 8, minute: 0));
      expect(d.end, isNull);
      expect(d.begin, (hour: 9, minute: 0));
    });

    test('escolher dias da semana leva a primeira vez ao próximo deles', () {
      final d = TaskDraft(dueDate: monday)
        ..setRepeat(Repeat.semanal, today: monday)
        ..toggleWeekday(DateTime.wednesday, today: monday)
        ..toggleWeekday(DateTime.monday, today: monday);
      expect(d.shownWeekdays, {DateTime.wednesday});
      expect(d.day, DateTime(2026, 11, 25));
      expect(d.upcoming(monday), [
        DateTime(2026, 11, 25),
        DateTime(2026, 12, 2),
        DateTime(2026, 12, 9),
      ]);
      // Sem nenhum dia, deixa de repetir.
      d.toggleWeekday(DateTime.wednesday, today: monday);
      expect(d.repeats, isFalse);
    });

    test('os sete dias marcados viram "todo dia"', () {
      final d = TaskDraft(dueDate: monday)
        ..setRepeat(Repeat.semanal, today: monday);
      for (var w = DateTime.tuesday; w <= DateTime.sunday; w++) {
        d.toggleWeekday(w, today: monday);
      }
      expect(d.repeat, Repeat.diaria);
    });

    test('início e fim em dias diferentes são preservados', () {
      final task = makeTask(
        'viagem',
        startAt: DateTime(2026, 11, 23, 8),
        dueAt: DateTime(2026, 11, 26, 18),
        hasTime: true,
      );
      final d = TaskDraft.fromTask(task, const {});
      expect(d.spansDays, isTrue);
      final f = d.toFields(now);
      expect((f.startAt, f.dueAt), (task.startAt, task.dueAt));
    });
  });
}
