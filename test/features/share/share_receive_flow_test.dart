import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_cadence/app/router.dart';
import 'package:my_cadence/data/repositories/books_repository.dart';
import 'package:my_cadence/data/repositories/cards_repository.dart';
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

  testWidgets('texto compartilhado pode virar flashcard com lados invertidos', (
    tester,
  ) async {
    final db = await pumpApp(
      tester,
      seed: (db) => CardsRepository(db.cardsDao).createDeck(name: 'Inglês'),
    );
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    unawaited(
      router.push(
        Routes.share,
        extra: const SharedTextPayload(text: 'ubiquitous\nonipresente'),
      ),
    );
    await settle(tester);

    await tester.tap(find.text('Card'));
    await settle(tester);

    await tester.tap(find.text('Inverter frente e verso'));
    await settle(tester);

    await tester.tap(find.text('Salvar'));
    await settle(tester);

    final cards = (await tester.runAsync(
      () => CardsRepository(db.cardsDao).watchCards().first,
    ))!;
    expect(cards, hasLength(1));
    expect(cards.single.front, 'onipresente');
    expect(cards.single.back, 'ubiquitous');
  });

  testWidgets('texto compartilhado pode virar página em um book', (
    tester,
  ) async {
    late String bookId;
    final db = await pumpApp(
      tester,
      seed: (db) async {
        bookId = await BooksRepository(db.booksDao)
            .createBook(title: 'Estudos');
      },
    );
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    unawaited(
      router.push(
        Routes.share,
        extra: const SharedTextPayload(
          subject: 'Resumo SQLite',
          text: 'WAL melhora concorrência de leitura.',
        ),
      ),
    );
    await settle(tester);

    await tester.tap(find.text('Nota'));
    await settle(tester);

    await tester.tap(find.text('Salvar'));
    await settle(tester);

    final pages = (await tester.runAsync(
      () => BooksRepository(db.booksDao).watchPages(bookId).first,
    ))!;
    expect(pages, hasLength(1));
    expect(pages.single.title, 'Resumo SQLite');
    expect(pages.single.content, contains('WAL melhora concorrência'));
  });
}
