import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/shared/widgets/app_drawer.dart';
import 'package:my_cadence/shared/widgets/form_controls.dart';

import '../../helpers/pump_app.dart';

Future<void> openTrashFromDrawer(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Abrir menu de navegação'));
  await settle(tester);
  await tester.tap(
    find.descendant(of: find.byType(AppDrawer), matching: find.text('Lixeira')),
  );
  await settle(tester);
}

void main() {
  testWidgets('Lixeira lista itens excluídos e restaura tarefa e tag', (
    tester,
  ) async {
    final db = await pumpApp(
      tester,
      seed: (db) async {
        final tasks = TasksRepository(db.tasksDao, db.tagsDao);

        final taskId = await tasks.createTask(title: 'Tarefa apagada');
        await tasks.deleteTask(taskId);

        final tagId = await tasks.createTag(name: 'Antiga', colorKey: 'azul');
        await tasks.deleteTag(tagId);
      },
    );

    await openTrashFromDrawer(tester);

    expect(find.text('Tarefa apagada'), findsOneWidget);
    expect(find.text('Antiga'), findsOneWidget);

    // Filtra por Tags e restaura.
    await tester.tap(find.text('Tags'));
    await settle(tester);
    expect(find.text('Tarefa apagada'), findsNothing);
    await tester.tap(find.text('Restaurar'));
    await settle(tester);
    expect(find.text('"Antiga" restaurado.'), findsOneWidget);

    // Volta para Tudo e restaura a tarefa.
    await tester.ensureVisible(find.text('Tudo'));
    await tester.tap(find.text('Tudo'));
    await settle(tester);

    final taskTile = find.ancestor(
      of: find.text('Tarefa apagada'),
      matching: find.byType(LinkRow),
    );
    await tester.tap(
      find.descendant(of: taskTile, matching: find.text('Restaurar')),
    );
    await settle(tester);

    final tasksRepo = TasksRepository(db.tasksDao, db.tagsDao);

    final liveTasks = (await tester.runAsync(
      () => tasksRepo.watchAllTasks().first,
    ))!;
    expect(liveTasks.map((t) => t.title), ['Tarefa apagada']);

    final liveTags = (await tester.runAsync(
      () => tasksRepo.watchTags().first,
    ))!;
    expect(liveTags.map((t) => t.name), ['Antiga']);
  });
}
