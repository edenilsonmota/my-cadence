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
    expect(find.text('Não feitas'), findsOneWidget);
    // Nos números do topo e em "Onde foi o tempo".
    expect(find.text('50 min'), findsWidgets);
    expect(find.text('Você focou 50\u00a0min até aqui.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Faculdade'),
      200,
      scrollable: list,
    );
    expect(find.text('100%'), findsOneWidget);

    // Tocar numa barra troca o título pelo dia dela.
    final bar = find.bySemanticsLabel('seg, 23 nov: 50 min');
    await tester.scrollUntilVisible(bar, -200, scrollable: list);
    await tester.ensureVisible(bar);
    await settle(tester);
    await tester.tap(bar);
    await settle(tester);
    expect(find.text('seg, 23 nov'), findsOneWidget);
    expect(find.text('Foco nesta semana'), findsNothing);

    // O mês vale para a tela toda.
    await tester.scrollUntilVisible(find.text('Mês'), -200, scrollable: list);
    await tester.ensureVisible(find.text('Mês'));
    await settle(tester);
    await tester.tap(find.text('Mês'));
    await settle(tester);
    expect(
      find.text('Você focou 1\u00a0h\u00a020\u00a0min até aqui.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Sem tag'),
      200,
      scrollable: list,
    );
    expect(find.text('63%'), findsOneWidget);
    await tester.ensureVisible(find.text('Por tarefa'));
    await settle(tester);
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

  testWidgets('o card comenta o período e leva a reagendar as atrasadas', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final tasks = TasksRepository(db.tasksDao, db.tagsDao);
        final work = await tasks.createTask(title: 'Relatório');
        final study = await tasks.createTask(title: 'Inglês');
        await tasks.setTaskTags(work, {
          await tasks.createTag(name: 'Trabalho', colorKey: 'azul'),
        });
        await tasks.setTaskTags(study, {
          await tasks.createTag(name: 'Estudo', colorKey: 'verde'),
        });
        await tasks.createTask(title: 'Velha', dueAt: d(2));
        final pomodoro = PomodoroRepository(db.pomodoroDao);
        for (final (at, minutes, task) in [
          (d(23, 8), 90, work),
          (d(23, 10), 30, study),
          (d(16, 8), 60, study),
        ]) {
          await pomodoro.logManualFocus(
            taskId: task,
            startedAt: at,
            duration: Duration(minutes: minutes),
          );
        }
      },
    );
    await tester.tap(find.text('Métricas'));
    await settle(tester);
    expect(find.textContaining('na semana passada até aqui.'), findsOneWidget);
    expect(find.textContaining('Trabalho passou Estudo'), findsOneWidget);

    // O que ficou para trás tem o próprio card.
    expect(find.text('O que ficou para trás'), findsOneWidget);
    expect(
      find.text('1 tarefa passou do prazo há mais de uma semana.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Reagendar'));
    await settle(tester);
    expect(find.text('Revisão da semana'), findsOneWidget);
  });

  testWidgets('sem dados, as seções mostram estados vazios', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Métricas'));
    await settle(tester);
    expect(find.text('0 min'), findsOneWidget);
    expect(find.textContaining('Ainda tenho pouco'), findsOneWidget);
    expect(find.text('Iniciar foco'), findsNothing);
    expect(find.text('O que ficou para trás'), findsNothing);
    for (final text in [
      'Nenhum foco registrado no período.',
      'Nenhum foco no período.',
      'Nenhuma rotina neste período.',
      'Nenhuma tarefa com tempo previsto teve foco neste período.',
    ]) {
      await tester.scrollUntilVisible(find.text(text), 200, scrollable: list);
    }
  });
}
