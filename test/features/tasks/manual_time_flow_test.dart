import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/repositories/pomodoro_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/mobile/cadence_navigation_bar.dart';

import '../../helpers/pump_app.dart';

TasksRepository tasksOf(AppDatabase db) =>
    TasksRepository(db.tasksDao, db.tagsDao);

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

void main() {
  testWidgets('registra tempo à mão pelo hub e pode excluir', (tester) async {
    final db = await pumpApp(
      tester,
      seed: (db) => tasksOf(db).createTask(title: 'Relatório'),
    );
    await openHub(tester, 'Relatório');

    await tester.dragUntilVisible(
      find.text('Registrar tempo'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await settle(tester);
    await tester.tap(find.text('Registrar tempo'));
    await settle(tester);
    await tester.tap(find.text('2 h'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar tempo'));
    await settle(tester);

    expect(find.text('2 h registrados.'), findsOneWidget);
    final sessions = (await tester.runAsync(
      () => db.select(db.pomodoroSessions).get(),
    ))!;
    final s = sessions.single;
    expect(s.manual, isTrue);
    expect(s.endedAt!.difference(s.startedAt), const Duration(hours: 2));
    // Hoje, terminando agora (relógio do teste: meio-dia).
    expect(s.endedAt, DateTime(2026, 11, 23, 12));

    // O hub mostra o tempo e o registro.
    await tester.dragUntilVisible(
      find.text('Registros manuais'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await settle(tester);
    expect(find.text('2 h'), findsNWidgets(2));

    // Sem o aviso, que fica por cima do fim da lista.
    ScaffoldMessenger.of(tester.element(find.byTooltip('Excluir registro')))
        .clearSnackBars();
    await settle(tester);
    await tester.ensureVisible(find.byTooltip('Excluir registro'));
    await settle(tester);
    await tester.tap(find.byTooltip('Excluir registro'));
    await settle(tester);
    final left = (await tester.runAsync(
      () =>
          PomodoroRepository(db.pomodoroDao)
              .watchSessionsOfTasks([s.taskId!])
              .first,
    ))!;
    expect(left, isEmpty);
  });
}
