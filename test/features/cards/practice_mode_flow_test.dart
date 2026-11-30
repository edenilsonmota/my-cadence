import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/card_schedule.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/cards_repository.dart';
import 'package:my_cadence/features/cards/review_queue.dart';

import '../../helpers/pump_app.dart';

void main() {
  test('buildPracticeQueue inclui cards futuros e ignora suspensos', () {
    final future = DateTime(2026, 12, 30);
    Flashcard card(String id, {bool suspended = false}) => Flashcard(
      id: id,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      dirty: true,
      front: 'f-$id',
      back: 'b-$id',
      state: CardState.review,
      due: future,
      suspended: suspended,
    );

    final queue = buildPracticeQueue([
      card('c2'),
      card('c1'),
      card('s1', suspended: true),
    ]);
    expect(queue.map((c) => c.id), ['c1', 'c2']);
  });

  testWidgets(
    'prática livre invertida mostra verso primeiro e não altera FSRS',
    (tester) async {
      late String deckId;
      late String cardId;
      final futureDue = DateTime(2026, 12, 15, 10);
      final db = await pumpApp(
        tester,
        seed: (db) async {
          final repo = CardsRepository(db.cardsDao);
          deckId = await repo.createDeck(name: 'Idiomas');
          cardId = await repo.createCard(
            front: 'Apple',
            back: 'Maçã',
            // Vencimento no futuro: 0 cards vencidos hoje.
            now: futureDue,
            deckId: deckId,
          );
        },
      );

      // Vai para a aba Revisar e abre o deck.
      await tester.tap(find.text('Revisar'));
      await settle(tester);
      await tester.tap(find.text('Idiomas'));
      await settle(tester);

      // Mesmo com 0 vencidos, o botão Praticar está disponível.
      await tester.tap(find.text('Praticar'));
      await settle(tester);
      await tester.tap(find.text('Invertido (Verso → Frente)'));
      await settle(tester);

      expect(find.text('Prática livre'), findsOneWidget);
      expect(find.textContaining('Verso → Frente'), findsOneWidget);
      // Verso aparece como pergunta; frente só após revelar.
      expect(find.text('Maçã'), findsOneWidget);
      expect(find.text('Apple'), findsNothing);

      await tester.tap(find.text('Mostrar resposta'));
      await settle(tester);
      expect(find.text('Apple'), findsOneWidget);

      // Repetir depois mantém o card na fila.
      await tester.tap(find.text('Repetir depois'));
      await settle(tester);
      expect(find.text('Maçã'), findsOneWidget);

      await tester.tap(find.text('Mostrar resposta'));
      await settle(tester);
      await tester.tap(find.text('Acertei'));
      await settle(tester);

      expect(find.text('Praticar novamente'), findsOneWidget);

      // Confere que o FSRS e o histórico de revisões não foram tocados.
      final repo = CardsRepository(db.cardsDao);
      final after = (await tester.runAsync(() => repo.getCard(cardId)))!;
      final logs = (await tester.runAsync(
        () => repo.watchReviewLogsSince(DateTime(2026)).first,
      ))!;
      expect(CardSchedule.of(after).due, futureDue);
      expect(logs, isEmpty);
    },
  );
}
