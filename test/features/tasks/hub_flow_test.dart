import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/pomodoro_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/shared/widgets/cadence_navigation_bar.dart';

import '../../helpers/pump_app.dart';

TasksRepository tasksOf(AppDatabase db) =>
    TasksRepository(db.tasksDao, db.tagsDao);

/// Abre o hub da primeira tarefa raiz pela aba Tarefas.
Future<void> openHub(WidgetTester tester, String title) async {
  await tester.tap(
    find.descendant(
      of: find.byType(CadenceNavigationBar),
      matching: find.text('Tarefas'),
    ),
  );
  await settle(tester);
  await tester.tap(find.text(title));
  await settle(tester);
}

Future<void> scrollTo(WidgetTester tester, Finder finder) =>
    tester.dragUntilVisible(
      finder,
      find.byType(ListView).first,
      const Offset(0, -200),
    );

void main() {
  testWidgets('tarefa sem foco mostra o Pomodoro como atalho', (tester) async {
    await pumpApp(
      tester,
      seed: (db) => tasksOf(db).createTask(title: 'Mercado'),
    );
    await openHub(tester, 'Mercado');

    expect(find.text('Adicionar'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Pomodoro'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Registrar tempo'), findsOneWidget);
    expect(find.text('Iniciar foco'), findsNothing);
  });

  testWidgets('excluir a tarefa é direto, com desfazer', (tester) async {
    final db = await pumpApp(
      tester,
      seed: (db) => tasksOf(db).createTask(title: 'Solta'),
    );
    await openHub(tester, 'Solta');
    await tester.tap(find.byTooltip('Excluir'));
    await settle(tester);
    Future<List<Task>> live() async =>
        (await tester.runAsync(() => tasksOf(db).watchAllTasks().first))!;
    expect(await live(), isEmpty);
    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect((await live()).single.title, 'Solta');
  });

  testWidgets('pomodoro soma subtarefas e mostra estimado × feito', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final tasks = tasksOf(db);
        final pomodoro = PomodoroRepository(db.pomodoroDao);
        final root = await tasks.createTask(
          title: 'TCC',
          estimatedMinutes: 100,
        );
        final child = await tasks.createTask(title: 'Cap. 1', parentId: root);
        for (final (task, hour) in [(root, 8), (child, 9)]) {
          final id = await pomodoro.startSession(
            kind: PomodoroKind.foco,
            plannedMinutes: 25,
            startedAt: DateTime(2026, 11, 23, hour),
            taskId: task,
          );
          await pomodoro.finishSession(
            id,
            endedAt: DateTime(2026, 11, 23, hour, 25),
            completed: true,
          );
        }
      },
    );
    await openHub(tester, 'TCC');

    await scrollTo(tester, find.text('Iniciar foco'));
    expect(find.text('Tempo de foco: 50 min'), findsOneWidget);
    expect(find.textContaining('2 sessões de foco'), findsOneWidget);
    expect(find.text('Estimado × feito: 50 min de 1 h 40 min'), findsOneWidget);
  });
}
