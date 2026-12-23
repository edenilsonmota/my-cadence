import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';

import '../../helpers/pump_app.dart';

TasksRepository _repoOf(AppDatabase db) =>
    TasksRepository(db.tasksDao, db.tagsDao);

void main() {
  testWidgets('TaskTile no Hoje mostra intervalo hora início – hora fim', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) => _repoOf(db).createTask(
        title: 'Treino',
        startAt: DateTime(2026, 11, 23, 9),
        dueAt: DateTime(2026, 11, 23, 10, 30),
        hasTime: true,
      ),
    );

    expect(find.text('Treino'), findsOneWidget);
    expect(find.text('Até 10:30'), findsOneWidget);
  });

  testWidgets(
    'hub da rotina abre histórico completo, busca por dia e alterna status',
    (tester) async {
      late String routineId;
      final db = await pumpApp(
        tester,
        seed: (db) async {
          final repo = _repoOf(db);
          routineId = await repo.createTask(
            title: 'Inglês',
            kind: TaskKind.rotina,
            dueAt: DateTime(2026, 11, 23, 8),
            hasTime: true,
            recurrenceRule: 'FREQ=DAILY',
          );
          // seg 16 (feita), ter 17 (não feita), qua 18 (feita), qui 19 (não feita)
          await repo.addCompletion(
            routineId,
            DateTime(2026, 11, 16, 8),
            status: OccurrenceStatus.concluida,
          );
          await repo.addCompletion(
            routineId,
            DateTime(2026, 11, 17, 8),
            status: OccurrenceStatus.naoConcluida,
          );
          await repo.addCompletion(
            routineId,
            DateTime(2026, 11, 18, 8),
            status: OccurrenceStatus.concluida,
          );
          await repo.addCompletion(
            routineId,
            DateTime(2026, 11, 19, 8),
            status: OccurrenceStatus.naoConcluida,
          );
        },
      );

      await tester.tap(find.text('Inglês'));
      await settle(tester);

      final historyButton = find.text('2 de 4 feitas');
      await tester.dragUntilVisible(
        historyButton,
        find.byType(ListView).first,
        const Offset(0, -200),
      );
      await settle(tester);

      expect(historyButton, findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('19 nov: Não concluída')),
        findsOneWidget,
      );

      // Abre a tela de histórico completo.
      await tester.tap(historyButton);
      await settle(tester);

      expect(find.text('Todos (4)'), findsOneWidget);
      expect(find.text('Concluídas (2)'), findsOneWidget);
      expect(find.text('Não concluídas (2)'), findsOneWidget);
      expect(find.text('Qui, 19 nov'), findsOneWidget);
      expect(find.text('Qua, 18 nov'), findsOneWidget);
      expect(find.text('Ter, 17 nov'), findsOneWidget);
      expect(find.text('Seg, 16 nov'), findsOneWidget);

      // Filtra por "Não concluídas" e marca quinta (19/11) como concluída.
      final missedChip = find.text('Não concluídas (2)');
      await tester.ensureVisible(missedChip);
      await tester.tap(missedChip);
      await settle(tester);

      expect(find.text('Qui, 19 nov'), findsOneWidget);
      expect(find.text('Qua, 18 nov'), findsNothing);

      await tester.tap(find.text('Qui, 19 nov'));
      await settle(tester);

      expect(find.text('3 concluídas'), findsOneWidget);
      expect(find.text('1 não concluída'), findsOneWidget);

      // Volta para Todos, busca por "18/11" e marca quarta como não concluída.
      final allChip = find.text('Todos (4)');
      await tester.ensureVisible(allChip);
      await tester.tap(allChip);
      await settle(tester);

      await tester.enterText(find.byType(TextField), '18/11');
      await settle(tester);

      expect(find.text('Qua, 18 nov'), findsOneWidget);
      expect(find.text('Seg, 16 nov'), findsNothing);

      await tester.tap(find.text('Qua, 18 nov'));
      await settle(tester);

      // Persiste no banco: 19/11 concluída e 18/11 não concluída.
      final rows = (await tester.runAsync(
        () => _repoOf(db).watchCompletions(routineId).first,
      ))!;
      final byDay = {for (final r in rows) r.occurrence.day: r.status};
      expect(byDay[19], OccurrenceStatus.concluida);
      expect(byDay[18], OccurrenceStatus.naoConcluida);
      expect(byDay[17], OccurrenceStatus.naoConcluida);
      expect(byDay[16], OccurrenceStatus.concluida);
    },
  );

  testWidgets('registra o tempo de um dia que já passou e corrige', (
    tester,
  ) async {
    late String id;
    final db = await pumpApp(
      tester,
      seed: (db) async {
        final repo = _repoOf(db);
        id = await repo.createTask(
          title: 'Inglês',
          dueAt: DateTime(2026, 11, 23, 8),
          hasTime: true,
          recurrenceRule: 'FREQ=DAILY',
        );
        await repo.addCompletion(id, DateTime(2026, 11, 18, 8));
        await repo.addCompletion(
          id,
          DateTime(2026, 11, 19, 8),
          status: OccurrenceStatus.naoConcluida,
        );
      },
    );
    await tester.tap(find.text('Inglês'));
    await settle(tester);
    final history = find.text('1 de 2 feitas');
    await tester.dragUntilVisible(
      history,
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await settle(tester);
    await tester.tap(history);
    await settle(tester);

    // Só o dia feito oferece o registro.
    await tester.tap(find.text('Registrar tempo'));
    await settle(tester);
    await tester.tap(find.text('1 h'));
    await settle(tester);
    final save = find.widgetWithText(FilledButton, 'Registrar tempo');
    await tester.ensureVisible(save);
    await settle(tester);
    await tester.tap(save);
    await settle(tester);

    final saved = (await tester.runAsync(
      () => db.select(db.pomodoroSessions).get(),
    ))!.single;
    expect(saved.taskId, id);
    expect(saved.manual, isTrue);
    expect(saved.startedAt, DateTime(2026, 11, 18, 8)); // a hora da rotina
    expect(find.text('Registrar tempo'), findsNothing);

    // O tempo aparece no dia; tocar nele deixa apagar.
    await tester.tap(find.widgetWithText(TextButton, '1 h'));
    await settle(tester);
    expect(find.text('já registrado, às 08:00'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Excluir registro'));
    await settle(tester);
    await tester.tap(find.byTooltip('Excluir registro'));
    await settle(tester);
    expect(find.text('já registrado, às 08:00'), findsNothing);
  });
}
