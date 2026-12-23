import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/pomodoro_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';

import '../../helpers/pump_app.dart';

final list = find.byType(Scrollable).first;

// "Hoje" dos testes: segunda, 23/11/2026, meio-dia.
DateTime d(int day, [int h = 0, int m = 0]) => DateTime(2026, 11, day, h, m);

void main() {
  testWidgets('métricas de foco e rotinas refletem o banco', (tester) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final tasks = TasksRepository(db.tasksDao, db.tagsDao);
        final calc = await tasks.createTask(
          title: 'Cálculo',
          estimatedMinutes: 100,
        );
        final tag = await tasks.createTag(name: 'Faculdade', colorKey: 'azul');
        await tasks.setTaskTags(calc, {tag});
        final routine = await tasks.createTask(
          title: 'Correr',
          dueAt: d(24),
          recurrenceRule: 'FREQ=DAILY',
        );
        await tasks.addCompletion(routine, d(20));
        await tasks.addCompletion(routine, d(23));

        final pomodoro = PomodoroRepository(db.pomodoroDao);
        Future<void> focus(DateTime at, int minutes, {String? task}) async {
          final id = await pomodoro.startSession(
            kind: PomodoroKind.foco,
            plannedMinutes: minutes,
            startedAt: at,
            taskId: task,
          );
          await pomodoro.finishSession(
            id,
            endedAt: at.add(Duration(minutes: minutes)),
            completed: true,
          );
        }

        await focus(d(23, 9), 25, task: calc);
        await focus(d(23, 10), 25, task: calc);
        await focus(d(20, 9), 30);
        await pomodoro.startSession(
          kind: PomodoroKind.pausaCurta,
          plannedMinutes: 5,
          startedAt: d(23, 11),
        );
      },
    );
    await tester.tap(find.text('Métricas'));
    await settle(tester);

    // Semana (começa hoje, segunda): só os 50 min de hoje.
    expect(find.text('Foco nesta semana'), findsOneWidget);
    expect(find.text('50 min'), findsNWidgets(2)); // total e a tag
    expect(
      find.text('50 min a mais que na semana passada até aqui'),
      findsOneWidget,
    );
    expect(find.text('Faculdade'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);

    // Tocar numa barra troca o número grande pelo dela.
    await tester.tap(find.bySemanticsLabel('seg, 23 nov: 50 min'));
    await settle(tester);
    expect(find.text('seg, 23 nov'), findsOneWidget);
    expect(find.text('Foco nesta semana'), findsNothing);

    // O mês vale para a tela toda.
    await tester.tap(find.text('Mês'));
    await settle(tester);
    expect(find.text('1 h 20 min'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sem tag'),
      200,
      scrollable: list,
    );
    expect(find.text('63%'), findsOneWidget);
    await tester.ensureVisible(find.text('Por tarefa'));
    await tester.tap(find.text('Por tarefa'));
    await settle(tester);
    expect(find.text('Sem tarefa'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Correr'), 200, scrollable: list);
    expect(find.text('2 de 2'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('levou 50 min, previsto 1 h 40 min'),
      200,
      scrollable: list,
    );
  });

  testWidgets('sem dados, as seções mostram estados vazios', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Métricas'));
    await settle(tester);
    expect(find.text('0 min'), findsOneWidget);
    expect(find.text('Iniciar foco'), findsOneWidget); // no lugar do gráfico
    for (final text in [
      'Nenhum foco no período.',
      'Nenhuma rotina neste período.',
      'Nenhuma tarefa com tempo previsto teve foco neste período.',
    ]) {
      await tester.scrollUntilVisible(find.text(text), 200, scrollable: list);
    }
  });
}
