import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/pomodoro_repository.dart';
import 'package:my_cadence/data/repositories/settings_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/data/repositories/templates_repository.dart';

final _now = DateTime(2026, 11, 24, 12);

/// Um pouco de tudo, em todas as tabelas sincronizadas.
Future<void> seedEverything(AppDatabase db) async {
  final tasks = TasksRepository(db.tasksDao, db.tagsDao);
  final pomodoro = PomodoroRepository(db.pomodoroDao);
  final settings = SettingsRepository(db.settingsDao);

  final parent = await tasks.createTask(
    title: 'Estudar',
    kind: TaskKind.estudo,
    dueAt: DateTime(2026, 11, 25, 14),
    hasTime: true,
    recurrenceRule: 'FREQ=DAILY',
    reminderMinutesBefore: 15,
    reminderMode: ReminderMode.alarme,
    colorKey: 'violeta',
    iconKey: 'brain',
    estimatedPomodoros: 4,
  );
  final child = await tasks.createTask(title: 'Parte 1', parentId: parent);
  await tasks.setStatus(child, TaskStatus.feita, now: _now);
  final gone = await tasks.createTask(title: 'Excluída');
  await tasks.deleteTask(gone);
  final tag = await tasks.createTag(name: 'Faculdade', colorKey: 'azul');
  await tasks.setTaskTags(parent, {tag});
  await tasks.addCompletion(parent, DateTime(2026, 11, 23, 14));

  final session = await pomodoro.startSession(
    kind: PomodoroKind.foco,
    plannedMinutes: 25,
    startedAt: DateTime(2026, 11, 24, 9),
    taskId: parent,
  );
  await pomodoro.finishSession(
    session,
    endedAt: DateTime(2026, 11, 24, 9, 25),
    completed: true,
  );

  await TemplatesRepository(db.templatesDao)
      .createTemplate(name: 'Prova', payload: '{"title":"Prova"}');

  await settings.setString('pomodoro.focus', '30');
  await settings.setString('calendar.mode', 'mes'); // do aparelho
}
