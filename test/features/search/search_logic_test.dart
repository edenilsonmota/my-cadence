import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/features/search/search_logic.dart';

import '../tasks/fixtures.dart';

void main() {
  test('trecho em volta do termo, sem acento', () {
    expect(
      snippetAround(
        'A segunda lei da dinâmica diz algo',
        'dinamica',
        radius: 5,
      ),
      '…lei da dinâmica diz…',
    );
  });

  test('busca no título e nas notas, título primeiro, mínimo de 2 letras', () {
    final hits = searchTasks('newton', [
      makeTask('t1').copyWith(notes: const Value('Ver as leis de Newton')),
      makeTask('t2', title: 'Outra'),
      makeTask('t3', title: 'Revisar Newton'),
      makeTask(
        't4',
        title: 'Newton apagada',
      ).copyWith(deletedAt: Value(DateTime(2026, 11, 20))),
    ]);
    expect(hits.map((h) => (h.id, h.snippet)), [
      ('t3', null),
      ('t1', 'Ver as leis de Newton'),
    ]);
    expect(searchTasks('n', [makeTask('a', title: 'n')]), isEmpty);
  });
}
