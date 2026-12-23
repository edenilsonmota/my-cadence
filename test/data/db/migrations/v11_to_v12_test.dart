import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';

import 'app/generated/schema.dart';
import 'app/generated/schema_v11.dart' as v11;

/// v11 → v12: saem books, decks, flashcards e os vínculos deles; tarefas,
/// tags, pomodoros e histórico de rotinas ficam como estavam.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;
  final t0 = DateTime(2026, 12, 1, 9).millisecondsSinceEpoch ~/ 1000;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('tarefa com book e card vinculados mantém tudo o que é dela', () async {
    final schema = await verifier.schemaAt(11);
    final old = v11.DatabaseAtV11(schema.newConnection());
    Future<void> insert(String table, Map<String, Object> values) {
      final row = {
        'id': '$table-1',
        'created_at': t0,
        'updated_at': t0,
        'dirty': 1,
        ...values,
      };
      return old.customStatement(
        'INSERT INTO $table (${row.keys.join(', ')}) '
        'VALUES (${List.filled(row.length, '?').join(', ')})',
        row.values.toList(),
      );
    }

    await old.customStatement('PRAGMA foreign_keys = ON');
    await insert('tasks', {
      'title': 'Estudar física',
      'notes': 'Capítulo 3',
      'status': 'aFazer',
      'recurrence_rule': 'FREQ=DAILY',
    });
    await insert('tags', {'name': 'Faculdade'});
    await insert('task_tags', {'task_id': 'tasks-1', 'tag_id': 'tags-1'});
    await insert('task_completions', {'task_id': 'tasks-1', 'occurrence': t0});
    await insert('pomodoro_sessions', {
      'task_id': 'tasks-1',
      'kind': 'foco',
      'started_at': t0,
      'planned_minutes': 25,
    });
    await insert('decks', {'name': 'Fórmulas'});
    await insert('notebooks', {'title': 'Física', 'task_id': 'tasks-1'});
    await insert('note_pages', {'notebook_id': 'notebooks-1', 'title': 'Leis'});
    await insert('flashcards', {
      'deck_id': 'decks-1',
      'task_id': 'tasks-1',
      'source_page_id': 'note_pages-1',
      'front': 'f',
      'back': 'v',
      'due': t0,
    });
    await insert('review_logs', {
      'card_id': 'flashcards-1',
      'rating': 3,
      'reviewed_at': t0,
    });
    await insert('task_page_links', {
      'task_id': 'tasks-1',
      'page_id': 'note_pages-1',
    });
    await insert('task_notebook_links', {
      'task_id': 'tasks-1',
      'notebook_id': 'notebooks-1',
    });
    await insert('task_deck_links', {
      'task_id': 'tasks-1',
      'deck_id': 'decks-1',
    });
    await old.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 12);

    final task = await db.select(db.tasks).getSingle();
    expect(
      (task.title, task.notes, task.recurrenceRule),
      ('Estudar física', 'Capítulo 3', 'FREQ=DAILY'),
    );
    expect((await db.select(db.tags).getSingle()).name, 'Faculdade');
    expect((await db.select(db.taskTags).getSingle()).taskId, task.id);
    expect((await db.select(db.taskCompletions).getSingle()).taskId, task.id);
    expect((await db.select(db.pomodoroSessions).getSingle()).taskId, task.id);
    // E a tarefa segue editável com as chaves estrangeiras ligadas.
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });
}
