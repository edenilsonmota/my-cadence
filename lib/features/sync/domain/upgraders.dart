/// Atualiza snapshots de esquemas antigos para o atual. Puro, sem Flutter.
library;

import '../../../data/db/legacy_kind.dart';
import 'snapshot.dart';

/// Esquema do banco nesta versão do app (igual a `AppDatabase.schemaVersion`;
/// um teste garante que andam juntos).
const currentSchemaVersion = 12;

typedef SnapshotUpgrader = Map<String, List<SyncRow>> Function(
  Map<String, List<SyncRow>> tables,
);

/// `upgraders[n]` leva as linhas da versão n para a n + 1.
final Map<int, SnapshotUpgrader> upgraders = {
  1: _v1ToV2,
  2: _v2ToV3,
  3: _v3ToV4,
  4: _v4ToV5,
  5: _v5ToV6,
  6: _v6ToV7,
  7: _v7ToV8,
  8: _v8ToV9,
  9: _v9ToV10,
  10: _v10ToV11,
  11: _v11ToV12,
};

/// v11 → v12: books, decks e flashcards saíram do app (só tarefas).
Map<String, List<SyncRow>> _v11ToV12(Map<String, List<SyncRow>> tables) => {
  for (final MapEntry(:key, :value) in tables.entries)
    if (!_removedInV12.contains(key)) key: value,
};

const _removedInV12 = {
  'review_logs',
  'flashcards',
  'task_page_links',
  'task_notebook_links',
  'task_deck_links',
  'note_pages',
  'notebooks',
  'decks',
};

/// v10 → v11: todo book ganha conteúdo próprio (`content`) estilo Notion e
/// deixa de usar o conceito separado de pasta (`is_folder` vira falso).
Map<String, List<SyncRow>> _v10ToV11(Map<String, List<SyncRow>> tables) => {
  ...tables,
  'notebooks': [
    for (final row in tables['notebooks'] ?? const <SyncRow>[])
      {...row, 'content': row['content'] ?? '', 'is_folder': false},
  ],
};

/// v9 → v10: books ganham hierarquia (`parent_notebook_id`, `sort_order`,
/// `is_folder`).
Map<String, List<SyncRow>> _v9ToV10(Map<String, List<SyncRow>> tables) => {
  ...tables,
  'notebooks': [
    for (final row in tables['notebooks'] ?? const <SyncRow>[])
      {
        ...row,
        'parent_notebook_id': row['parent_notebook_id'],
        'sort_order': row['sort_order'] ?? 0,
        'is_folder': row['is_folder'] ?? false,
      },
  ],
};

/// v8 → v9: tarefas ganham `skip_missed` (verdadeiro) e conclusões de rotina
/// ganham `status` (`concluida`).
Map<String, List<SyncRow>> _v8ToV9(Map<String, List<SyncRow>> tables) => {
  ...tables,
  'tasks': [
    for (final row in tables['tasks'] ?? const <SyncRow>[])
      {...row, 'skip_missed': row['skip_missed'] ?? true},
  ],
  'task_completions': [
    for (final row in tables['task_completions'] ?? const <SyncRow>[])
      {...row, 'status': row['status'] ?? 'concluida'},
  ],
};

/// v7 → v8 (mesma regra da migração do banco): `estimated_minutes` a partir
/// dos pomodoros estimados (× 25); cor/ícone próprios onde a aparência
/// dependia do tipo (`legacyKindFixes`); tabela `task_templates` vazia.
Map<String, List<SyncRow>> _v7ToV8(Map<String, List<SyncRow>> tables) {
  final tasks = tables['tasks'] ?? const <SyncRow>[];
  final tags = {
    for (final t in tables['tags'] ?? const <SyncRow>[])
      if (t['deleted_at'] == null) t['id'] as String: t,
  };
  final links =
      [
        for (final l in tables['task_tags'] ?? const <SyncRow>[])
          if (l['deleted_at'] == null && tags.containsKey(l['tag_id'])) l,
      ]..sort(
        (a, b) => (tags[a['tag_id']]!['name'] as String? ?? '').compareTo(
          tags[b['tag_id']]!['name'] as String? ?? '',
        ),
      );
  final firstTagColor = <String, String>{};
  for (final l in links) {
    firstTagColor.putIfAbsent(
      l['task_id']! as String,
      () => tags[l['tag_id']]!['color_key'] as String? ?? 'azul',
    );
  }
  final fixes = legacyKindFixes([
    for (final r in tasks)
      (
        id: r['id']! as String,
        parentId: r['parent_id'] as String?,
        kind: r['kind'] as String? ?? 'simples',
        colorKey: r['color_key'] as String?,
        iconKey: r['icon_key'] as String?,
        repeats: r['recurrence_rule'] != null,
      ),
  ], firstTagColor);
  SyncRow upgrade(SyncRow row) {
    final fix = fixes[row['id']];
    final pomodoros = row['estimated_pomodoros'];
    return {
      ...row,
      'estimated_minutes':
          row['estimated_minutes'] ??
          (pomodoros is int ? pomodoros * 25 : null),
      'color_key': ?fix?.colorKey,
      'icon_key': ?fix?.iconKey,
    };
  }

  return {
    ...tables,
    'tasks': [for (final r in tasks) upgrade(r)],
    'task_templates': tables['task_templates'] ?? const [],
  };
}

/// v6 → v7: sessões de pomodoro ganham `manual` (falso).
Map<String, List<SyncRow>> _v6ToV7(Map<String, List<SyncRow>> tables) => {
  ...tables,
  'pomodoro_sessions': [
    for (final row in tables['pomodoro_sessions'] ?? const <SyncRow>[])
      {...row, 'manual': row['manual'] ?? false},
  ],
};

/// v5 → v6: novas tabelas `task_notebook_links` e `task_deck_links` (vazias).
Map<String, List<SyncRow>> _v5ToV6(Map<String, List<SyncRow>> tables) => {
  ...tables,
  'task_notebook_links': tables['task_notebook_links'] ?? const [],
  'task_deck_links': tables['task_deck_links'] ?? const [],
};

/// v4 → v5: tarefas ganham `reminder_offsets` e `nag_interval_minutes` (nulos).
Map<String, List<SyncRow>> _v4ToV5(Map<String, List<SyncRow>> tables) => {
  ...tables,
  'tasks': [
    for (final row in tables['tasks'] ?? const <SyncRow>[])
      {
        ...row,
        'reminder_offsets': row['reminder_offsets'],
        'nag_interval_minutes': row['nag_interval_minutes'],
      },
  ],
};

/// v3 → v4: tarefas ganham `reminder_mode` (padrão `notificacao`).
Map<String, List<SyncRow>> _v3ToV4(Map<String, List<SyncRow>> tables) => {
  ...tables,
  'tasks': [
    for (final row in tables['tasks'] ?? const <SyncRow>[])
      {...row, 'reminder_mode': row['reminder_mode'] ?? 'notificacao'},
  ],
};

/// v2 → v3: páginas ganham `icon_key` (vazio).
Map<String, List<SyncRow>> _v2ToV3(Map<String, List<SyncRow>> tables) => {
  ...tables,
  'note_pages': [
    for (final row in tables['note_pages'] ?? const <SyncRow>[])
      {...row, 'icon_key': row['icon_key']},
  ],
};

/// O snapshot no esquema [target], aplicando os upgraders em sequência.
/// Lança [SnapshotFormatException] se for de um esquema mais novo.
Snapshot upgradeSnapshot(
  Snapshot snapshot, {
  int target = currentSchemaVersion,
}) {
  if (snapshot.schemaVersion > target) {
    throw const SnapshotFormatException(
      'Os dados foram gerados por uma versão mais nova do app. '
      'Atualize o app neste aparelho para sincronizar.',
    );
  }
  var tables = snapshot.tables;
  for (var v = snapshot.schemaVersion; v < target; v++) {
    final step = upgraders[v];
    if (step == null) {
      throw SnapshotFormatException('Não sei atualizar dados da versão $v.');
    }
    tables = step(tables);
  }
  return snapshot.copyWith(schemaVersion: target, tables: tables);
}

/// v1 → v2: cores ARGB das tags viram chave da paleta; tarefas e books
/// perdem `color`/`icon` e ganham `color_key`/`icon_key` (mesma regra da
/// migração do banco).
Map<String, List<SyncRow>> _v1ToV2(Map<String, List<SyncRow>> tables) {
  const tagColors = {
    0xFF1E88E5: 'azul',
    0xFF43A047: 'verde',
    0xFFF4511E: 'laranja',
    0xFF8E24AA: 'violeta',
    0xFFFDD835: 'ambar',
    0xFF00ACC1: 'ciano',
    0xFFD81B60: 'rosa',
    0xFF6D4C41: 'ardosia',
  };
  SyncRow without(SyncRow row, String column, SyncRow extra) => {
    for (final e in row.entries)
      if (e.key != column) e.key: e.value,
    ...extra,
  };
  return {
    ...tables,
    'tags': [
      for (final r in tables['tags'] ?? const <SyncRow>[])
        without(r, 'color', {'color_key': tagColors[r['color']] ?? 'azul'}),
    ],
    'tasks': [
      for (final r in tables['tasks'] ?? const <SyncRow>[])
        without(r, 'color', {'color_key': null, 'icon_key': null}),
    ],
    'notebooks': [
      for (final r in tables['notebooks'] ?? const <SyncRow>[])
        without(r, 'icon', {'color_key': null, 'icon_key': null}),
    ],
  };
}
