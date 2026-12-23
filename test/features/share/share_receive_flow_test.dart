import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_cadence/app/router.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/features/share/share_payload.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('texto compartilhado pode ser salvo como tarefa', (tester) async {
    final db = await pumpApp(tester);
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    unawaited(
      router.push(
        Routes.share,
        extra: const SharedTextPayload(
          subject: 'Ler artigo FSRS',
          text: 'https://example.com/fsrs',
        ),
      ),
    );
    await settle(tester);

    expect(find.text('Salvar no Cadence'), findsOneWidget);
    expect(find.text('Ler artigo FSRS'), findsOneWidget);

    await tester.tap(find.text('Salvar'));
    await settle(tester);

    final tasks = (await tester.runAsync(
      () => TasksRepository(db.tasksDao, db.tagsDao).watchAllTasks().first,
    ))!;
    expect(tasks, hasLength(1));
    expect(tasks.single.title, 'Ler artigo FSRS');
    expect(tasks.single.notes, 'https://example.com/fsrs');
  });
}
