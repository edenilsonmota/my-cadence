import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// Escritas que respeitam as regras de sincronização.
///
/// Toda inserção e atualização passa por aqui: grava `updatedAt = agora` e
/// `dirty = true`. Exclusão é sempre lógica (`deletedAt`). Os DAOs não devem
/// usar `into(...).insert`, `update(...)` ou `delete(...)` diretamente.
extension SyncWrites on DatabaseConnectionUser {
  Future<void> insertSynced<T extends SyncColumns, D>(
    TableInfo<T, D> table,
    Insertable<D> row,
  ) async {
    await into(table).insert(_Touched(row, Variable(DateTime.now())));
  }

  /// Insere algo que o app deduziu sozinho. [at] deve ser o mesmo em todos os
  /// aparelhos (ex.: a data da ocorrência), nunca "agora".
  Future<void> insertAutomatic<T extends SyncColumns, D>(
    TableInfo<T, D> table,
    Insertable<D> row, {
    required DateTime at,
  }) async {
    await into(table).insert(
      _Touched(
        row,
        Variable(at),
        extra: {'created_at': Variable<DateTime>(at)},
      ),
    );
  }

  /// Atualização que o app faz sozinho (virada de rotina, fim do Pomodoro).
  ///
  /// `updatedAt` anda só um segundo, em vez de ir para agora: assim uma edição
  /// da pessoa noutro aparelho, ainda não recebida aqui, sempre vence.
  Future<int> updateAutomatic<T extends SyncColumns, D>(
    TableInfo<T, D> table,
    String id,
    Insertable<D> patch,
  ) => (update(table)..where((t) => t.id.equals(id))).write(
    _Touched(patch, const CustomExpression<DateTime>('updated_at + 1')),
  );

  /// Atualiza a linha [id] (viva ou excluída) com as colunas de [patch].
  Future<int> updateSynced<T extends SyncColumns, D>(
    TableInfo<T, D> table,
    String id,
    Insertable<D> patch,
  ) {
    return (update(table)..where((t) => t.id.equals(id))).write(
      _Touched(patch, Variable(DateTime.now())),
    );
  }

  Future<int> softDeleteSynced<T extends SyncColumns, D>(
    TableInfo<T, D> table,
    String id,
  ) {
    final now = DateTime.now();
    return (update(
      table,
    )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).write(
      _Touched(
        RawValuesInsertable<D>({'deleted_at': Variable(now)}),
        Variable(now),
      ),
    );
  }
}

/// Acrescenta `updated_at` e `dirty` às colunas de outra escrita.
class _Touched<D> implements Insertable<D> {
  const _Touched(this.inner, this.updatedAt, {this.extra = const {}});

  final Insertable<D> inner;
  final Expression<DateTime> updatedAt;
  final Map<String, Expression> extra;

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) => {
    ...inner.toColumns(nullToAbsent),
    ...extra,
    'updated_at': updatedAt,
    'dirty': const Variable<bool>(true),
  };
}
