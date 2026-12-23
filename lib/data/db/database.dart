import 'dart:io' show Directory;

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

// Usado pelo código gerado (clientDefault do id em SyncColumns).
import '../../core/ids.dart';

import 'daos/pomodoro_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/tags_dao.dart';
import 'daos/tasks_dao.dart';
import 'daos/templates_dao.dart';
import 'database.steps.dart';
import 'enums.dart';
import 'legacy_kind.dart';
import 'tables/pomodoro.dart';
import 'tables/settings.dart';
import 'tables/tasks.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Tasks,
    TaskTemplates,
    TaskCompletions,
    Tags,
    TaskTags,
    PomodoroSessions,
    AppSettings,
  ],
  daos: [TasksDao, TagsDao, PomodoroDao, SettingsDao, TemplatesDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Banco do app no armazenamento do aparelho.
  ///
  /// Compartilhado entre isolates (as ações das notificações rodam em outro):
  /// quando os dois estão na mesma engine, as consultas observadas se
  /// atualizam dos dois lados.
  /// [directory]: pasta do arquivo (padrão: a de documentos do app, que no
  /// computador seria a pasta Documentos da pessoa).
  factory AppDatabase.open({Future<Directory> Function()? directory}) =>
      AppDatabase(
        driftDatabase(
          name: 'my_cadence',
          native: DriftNativeOptions(
            shareAcrossIsolates: true,
            databaseDirectory: directory,
          ),
        ),
      );

  // Ao mudar o esquema: incrementar a versão, rodar
  // `dart run drift_dev make-migrations` e escrever o passo em `onUpgrade`.
  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: stepByStep(
      // v2: cores por chave da paleta e ícones por chave do catálogo.
      from1To2: (m, schema) async {
        await m.alterTable(
          TableMigration(
            schema.tags,
            columnTransformer: {
              // As 8 cores ARGB que o app oferecia viram a chave equivalente.
              schema.tags.colorKey: const CustomExpression<String>(
                'CASE color '
                "WHEN 4280191205 THEN 'azul' "
                "WHEN 4282622023 THEN 'verde' "
                "WHEN 4294201630 THEN 'laranja' "
                "WHEN 4287505578 THEN 'violeta' "
                "WHEN 4294826037 THEN 'ambar' "
                "WHEN 4278234305 THEN 'ciano' "
                "WHEN 4292352864 THEN 'rosa' "
                "WHEN 4285353025 THEN 'ardosia' "
                "ELSE 'azul' END",
              ),
            },
          ),
        );
        // A cor ARGB das tarefas nunca foi gravada pela interface; o emoji
        // dos books não existe no catálogo de ícones. Os dois são descartados.
        await m.alterTable(
          TableMigration(
            schema.tasks,
            newColumns: [schema.tasks.colorKey, schema.tasks.iconKey],
          ),
        );
        await m.alterTable(
          TableMigration(
            schema.notebooks,
            newColumns: [schema.notebooks.colorKey, schema.notebooks.iconKey],
          ),
        );
      },
      // v3: ícone das páginas.
      from2To3: (m, schema) async {
        await m.addColumn(schema.notePages, schema.notePages.iconKey);
      },
      // v4: modo do lembrete nas tarefas (notificação ou alarme).
      from3To4: (m, schema) async {
        await m.addColumn(schema.tasks, schema.tasks.reminderMode);
      },
      // v5: múltiplos lembretes por tarefa e insistência se atrasar.
      from4To5: (m, schema) async {
        await m.addColumn(schema.tasks, schema.tasks.reminderOffsets);
        await m.addColumn(schema.tasks, schema.tasks.nagIntervalMinutes);
      },
      // v6: books e decks vinculados a tarefas.
      from5To6: (m, schema) async {
        await m.createTable(schema.taskNotebookLinks);
        await m.createTable(schema.taskDeckLinks);
      },
      // v7: tempo de foco registrado à mão.
      from6To7: (m, schema) async {
        await m.addColumn(
          schema.pomodoroSessions,
          schema.pomodoroSessions.manual,
        );
      },
      // v8: sem tipo de tarefa na interface (cor e ícone próprios gravados só
      // onde a aparência mudaria; ver `legacyKindFixes`), tempo estimado e
      // modelos.
      from7To8: (m, schema) async {
        await m.addColumn(schema.tasks, schema.tasks.estimatedMinutes);
        await m.createTable(schema.taskTemplates);
        await customStatement(
          'UPDATE tasks SET estimated_minutes = estimated_pomodoros * 25 '
          'WHERE estimated_pomodoros IS NOT NULL',
        );
        await _applyLegacyKindFixes();
      },
      // v9: rotinas não acumulativas (`skip_missed`) e status das ocorrências
      // no histórico (`concluida` | `naoConcluida`).
      from8To9: (m, schema) async {
        await m.addColumn(schema.tasks, schema.tasks.skipMissed);
        await m.addColumn(
          schema.taskCompletions,
          schema.taskCompletions.status,
        );
      },
      // v10: pastas e books aninhados (`parent_notebook_id`, `sort_order`,
      // `is_folder`).
      from9To10: (m, schema) async {
        await m.addColumn(schema.notebooks, schema.notebooks.parentNotebookId);
        await m.addColumn(schema.notebooks, schema.notebooks.sortOrder);
        await m.addColumn(schema.notebooks, schema.notebooks.isFolder);
        await m.createIndex(schema.notebooksParentSort);
      },
      // v11: todo book tem conteúdo próprio (`content`) no estilo Notion, sem
      // distinção de pasta (`is_folder` normalizado para falso).
      from10To11: (m, schema) async {
        await m.addColumn(schema.notebooks, schema.notebooks.content);
        await customStatement(
          'UPDATE notebooks SET is_folder = 0 WHERE is_folder = 1',
        );
      },
      // v12: o app virou só gerenciador de tarefas; books, decks, flashcards
      // e os vínculos deles saem do banco (filhas antes das mães).
      from11To12: (m, schema) async {
        for (final table in const [
          'review_logs',
          'flashcards',
          'task_page_links',
          'task_notebook_links',
          'task_deck_links',
          'note_pages',
          'notebooks',
          'decks',
        ]) {
          await m.deleteTable(table);
        }
      },
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Se a ação da notificação abrir uma segunda conexão (outra engine),
      // WAL e espera evitam "database is locked".
      await customStatement('PRAGMA journal_mode = WAL');
      await customStatement('PRAGMA busy_timeout = 5000');
    },
  );

  /// Passo de dados da v8: grava cor/ícone para quem dependia do tipo.
  Future<void> _applyLegacyKindFixes() async {
    final rows = await customSelect(
      'SELECT id, parent_id, kind, color_key, icon_key, recurrence_rule '
      'FROM tasks',
    ).get();
    final tagRows = await customSelect(
      'SELECT tt.task_id AS task_id, g.color_key AS color_key FROM task_tags tt '
      'JOIN tags g ON g.id = tt.tag_id '
      'WHERE tt.deleted_at IS NULL AND g.deleted_at IS NULL '
      'ORDER BY g.name',
    ).get();
    final firstTagColor = <String, String>{};
    for (final r in tagRows) {
      firstTagColor.putIfAbsent(
        r.read<String>('task_id'),
        () => r.read<String>('color_key'),
      );
    }
    final fixes = legacyKindFixes([
      for (final r in rows)
        (
          id: r.read<String>('id'),
          parentId: r.readNullable<String>('parent_id'),
          kind: r.read<String>('kind'),
          colorKey: r.readNullable<String>('color_key'),
          iconKey: r.readNullable<String>('icon_key'),
          repeats: r.readNullable<String>('recurrence_rule') != null,
        ),
    ], firstTagColor);
    for (final MapEntry(key: id, value: fix) in fixes.entries) {
      if (fix.colorKey case final c?) {
        await customStatement('UPDATE tasks SET color_key = ? WHERE id = ?', [
          c,
          id,
        ]);
      }
      if (fix.iconKey case final i?) {
        await customStatement('UPDATE tasks SET icon_key = ? WHERE id = ?', [
          i,
          id,
        ]);
      }
    }
  }
}
