import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';

import 'app/generated/schema.dart';
import 'app/generated/schema_v10.dart' as v10;
import 'app/generated/schema_v11.dart' as v11;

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
      await verifier.migrateAndValidate(db, 11);
      await db.close();

      final db11 = v11.DatabaseAtV11(schema.newConnection());
      addTearDown(db11.close);
      final book = await db11.select(db11.notebooks).getSingle();
      expect(book.title, 'Programação');
      expect(book.content, '');
      expect(book.isFolder, 0);
    },
  );
}
