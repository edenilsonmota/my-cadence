import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';

import 'app/generated/schema.dart';
import 'app/generated/schema_v10.dart' as v10;

/// v10 → v11: notebooks ganham `content` (`''`) e pastas legadas (`is_folder`)
/// viram books unificados estilo Notion (`isFolder == false`).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;
  final t0 = DateTime(2026, 12, 1, 9).millisecondsSinceEpoch ~/ 1000;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test(
    'books e pastas v10 migram para books unificados com content vazio',
    () async {
      final schema = await verifier.schemaAt(10);
      final old = v10.DatabaseAtV10(schema.newConnection());
      await old
          .into(old.notebooks)
          .insert(
            v10.NotebooksData(
              id: 'f1',
              createdAt: t0,
              updatedAt: t0,
              dirty: 1,
              title: 'Programação',
              sortOrder: 0,
              isFolder: 1,
            ),
          );
      await old.close();

      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 11);

      final book = await db.select(db.notebooks).getSingle();
      expect(book.title, 'Programação');
      expect(book.content, '');
      expect(book.isFolder, isFalse);
    },
  );
}
