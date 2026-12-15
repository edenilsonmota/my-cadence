import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';

import 'app/generated/schema.dart';
import 'app/generated/schema_v9.dart' as v9;

/// v9 → v10: notebooks ganham `parent_notebook_id` (`null`), `sort_order` (`0`)
/// e `is_folder` (`false`).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;
  final t0 = DateTime(2026, 12, 1, 9).millisecondsSinceEpoch ~/ 1000;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('books antigos migram para raiz como books normais', () async {
    final schema = await verifier.schemaAt(9);
    final old = v9.DatabaseAtV9(schema.newConnection());
    await old
        .into(old.notebooks)
        .insert(
          v9.NotebooksData(
            id: 'b1',
            createdAt: t0,
            updatedAt: t0,
            dirty: 1,
            title: 'Cálculo',
            colorKey: 'azul',
          ),
        );
    await old.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 10);

    final book = await db.select(db.notebooks).getSingle();
    expect(book.title, 'Cálculo');
    expect(book.parentNotebookId, isNull);
    expect(book.sortOrder, 0);
    expect(book.isFolder, isFalse);
  });
}
