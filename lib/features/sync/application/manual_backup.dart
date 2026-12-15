import 'dart:io';
import 'dart:typed_data';

import '../../books/book_attachments.dart';
import '../data/file_transport.dart';
import '../data/snapshot_repository.dart';
import '../domain/merge.dart';
import '../domain/snapshot.dart';
import '../domain/upgraders.dart';
import 'sync_engine.dart';

/// O que um arquivo de backup traz, para a prévia antes de importar.
class ImportPreview {
  ImportPreview(this.snapshot, {this.attachments = const {}})
    : tasks = _alive(snapshot, 'tasks'),
      cards = _alive(snapshot, 'flashcards'),
      books = _alive(snapshot, 'notebooks', where: (r) => r['task_id'] == null),
      pages = _alive(snapshot, 'note_pages');

  /// Já atualizado para o esquema atual.
  final Snapshot snapshot;
  final Map<String, Uint8List> attachments;
  final int tasks;
  final int cards;
  final int books;
  final int pages;

  DateTime get generatedAt => snapshot.generatedAt;
  String get deviceName => snapshot.deviceName;

  static int _alive(
    Snapshot s,
    String table, {
    bool Function(SyncRow)? where,
  }) => s
      .rows(table)
      .where((r) => r['deleted_at'] == null && (where?.call(r) ?? true))
      .length;
}

/// Exportar e importar o snapshot como arquivo (JSON ou `.zip` com anexos).
class ManualBackup {
  ManualBackup(
    this._repo,
    this._store,
    this._clock, {
    this.autoStore,
    this.attachments,
  });

  final SnapshotRepository _repo;
  final Future<LocalBackupStore> Function() _store;
  final DateTime Function() _clock;
  final AttachmentStore? attachments;

  /// Cópias automáticas diárias (pasta própria, para não disputar espaço
  /// com as cópias feitas antes de substituir).
  final Future<LocalBackupStore> Function()? autoStore;

  /// Intervalo entre cópias automáticas.
  static const autoEvery = Duration(hours: 24);

  /// Faz a cópia automática se a última tiver mais de [autoEvery]. Devolve o
  /// arquivo criado, ou `null` se ainda não era hora.
  Future<File?> autoBackupIfDue() async {
    final storeFn = autoStore;
    if (storeFn == null) return null;
    final store = await storeFn();
    final now = _clock();
    final files = await store.list();
    if (files.isNotEmpty) {
      final last = await files.first.lastModified();
      if (now.difference(last) < autoEvery) return null;
    }
    return store.save(await _repo.readLocal(now: now), now);
  }

  /// Arquivo com todos os dados deste aparelho: nome, snapshot e anexos locais.
  Future<({String name, Snapshot snapshot, Map<String, Uint8List> attachments})>
  export() async {
    final now = _clock();
    final snapshot = await _repo.readLocal(now: now);
    final files = <String, Uint8List>{};
    final store = attachments;
    if (store != null) {
      for (final name in referencedAttachments(snapshot)) {
        final bytes = await store.readLocal(name);
        if (bytes != null) files[name] = bytes;
      }
    }
    return (
      name: BackupFile.name(now, withAttachments: files.isNotEmpty),
      snapshot: snapshot,
      attachments: files,
    );
  }

  /// Valida o arquivo (`.json` ou `.zip`) e monta a prévia. Lança
  /// [SnapshotFormatException] (arquivo inválido, formato ou esquema mais novo).
  ImportPreview preview(List<int> bytes) {
    final decoded = BackupFile.decodeArchive(
      bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    );
    return ImportPreview(
      upgradeSnapshot(decoded.snapshot),
      attachments: decoded.attachments,
    );
  }

  Future<void> _restoreAttachments(Map<String, Uint8List> files) async {
    final store = attachments;
    if (store == null || files.isEmpty) return;
    for (final entry in files.entries) {
      if (!await store.hasLocal(entry.key)) {
        await store.writeLocal(entry.key, entry.value);
      }
    }
  }

  /// Mescla o arquivo com os dados locais (nada local é apagado).
  Future<MergeCounts> importMerge(ImportPreview preview) async {
    final now = _clock();
    final result = merge(
      await _repo.readLocal(now: now),
      preview.snapshot,
      now: now,
      checkInactive: false,
    );
    await _repo.apply(result);
    await _restoreAttachments(preview.attachments);
    return result.counts;
  }

  /// Substitui tudo pelos dados do arquivo, guardando antes uma cópia dos
  /// dados locais. Devolve o arquivo da cópia.
  Future<File> importReplace(ImportPreview preview) async {
    final now = _clock();
    final backup = await (await _store()).save(
      await _repo.readLocal(now: now),
      now,
    );
    await _repo.replaceAll(preview.snapshot, markDirty: true);
    await _restoreAttachments(preview.attachments);
    return backup;
  }
}
