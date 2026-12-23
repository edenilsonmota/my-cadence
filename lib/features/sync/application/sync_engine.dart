import '../../books/book_attachments.dart';
import '../data/snapshot_repository.dart';
import '../domain/merge.dart';
import '../domain/snapshot.dart';
import '../domain/sync_transport.dart';
import '../domain/upgraders.dart';

/// Todos os nomes de anexos (`cadence-asset://<nome>`) referenciados pelas
/// páginas e books de [snapshot].
Set<String> referencedAttachments(
  Snapshot snapshot, {
  bool includeDeleted = false,
}) {
  final names = <String>{};
  for (final table in const ['note_pages', 'notebooks']) {
    for (final row in snapshot.rows(table)) {
      if (!includeDeleted && row['deleted_at'] != null) continue;
      final content = row['content'] as String?;
      if (content != null && content.isNotEmpty) {
        names.addAll(extractAttachmentNames(content));
      }
    }
  }
  return names;
}

/// Resultado de uma execução (para o status e o log).
class SyncRun {
  const SyncRun({
    required this.skipped,
    this.counts,
    this.pushed = false,
    this.warnings = const [],
    this.attachmentsUploaded = 0,
    this.attachmentsDownloaded = 0,
  });

  /// Nada mudou dos dois lados: nem baixou nem enviou.
  final bool skipped;
  final MergeCounts? counts;
  final bool pushed;
  final List<String> warnings;
  final int attachmentsUploaded;
  final int attachmentsDownloaded;
}

/// Um ciclo de sincronização:
/// 1. lê a versão remota; sem alterações locais e com a mesma versão já
///    conhecida, não faz nada;
/// 2. baixa, mescla com o local e aplica no banco;
/// 3. envia o resultado só se a versão remota ainda for a lida (senão
///    repete, até 3 vezes);
/// 4. limpa `dirty` do que foi enviado e guarda a nova versão.
class SyncEngine {
  SyncEngine({
    required this.repo,
    required this.transport,
    required this.loadVersion,
    required this.saveVersion,
    required this.clock,
    this.attachments,
    this.attachmentTransport,
  });

  static const maxAttempts = 3;

  /// Idade mínima de um anexo sem referência para ser apagado do aparelho.
  static const pruneGrace = Duration(days: 1);

  final SnapshotRepository repo;
  final SyncTransport transport;
  final AttachmentStore? attachments;
  final AttachmentSyncTransport? attachmentTransport;

  /// Última versão remota conhecida (guardada localmente).
  final Future<String?> Function() loadVersion;
  final Future<void> Function(String version) saveVersion;
  final DateTime Function() clock;

  Future<({int uploaded, int downloaded})> _syncAttachments(
    Snapshot snapshot,
  ) async {
    final store = attachments;
    final remote = attachmentTransport;
    if (store == null || remote == null) return (uploaded: 0, downloaded: 0);

    final needed = referencedAttachments(snapshot);
    final keepAll = referencedAttachments(snapshot, includeDeleted: true);
    var uploaded = 0;
    var downloaded = 0;

    if (needed.isNotEmpty) {
      final remoteNames = await remote.listAttachments();
      final localNames = await store.listLocalNames();

      for (final name in needed) {
        if (localNames.contains(name) && !remoteNames.contains(name)) {
          final bytes = await store.readLocal(name);
          if (bytes != null) {
            await remote.uploadAttachment(name, bytes);
            uploaded++;
          }
        } else if (!localNames.contains(name) && remoteNames.contains(name)) {
          final bytes = await remote.downloadAttachment(name);
          if (bytes != null) {
            await store.writeLocal(name, bytes);
            downloaded++;
          }
        }
      }
    }

    // Uma imagem inserida durante este ciclo ainda não está em [snapshot].
    await store.pruneUnused(
      keepAll,
      modifiedBefore: clock().subtract(pruneGrace),
    );
    return (uploaded: uploaded, downloaded: downloaded);
  }

  Future<bool> _hasPendingAttachmentWork() async {
    final store = attachments;
    if (store == null || attachmentTransport == null) return false;
    final local = await repo.readLocal(now: clock());
    final needed = referencedAttachments(local);
    if (needed.isEmpty) return false;
    final localNames = await store.listLocalNames();
    return needed.any((name) => !localNames.contains(name));
  }

  Future<SyncRun> run() async {
    final known = await loadVersion();
    if (known != null &&
        known.isNotEmpty &&
        !await repo.hasDirty() &&
        !await _hasPendingAttachmentWork()) {
      if (await transport.version() == known) {
        return const SyncRun(skipped: true);
      }
    }

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      final now = clock();
      final remote = await transport.fetch();
      final local = await repo.readLocal(now: now);

      final Snapshot toSend;
      final bool changed;
      MergeCounts? counts;
      var warnings = const <String>[];
      final remoteSnapshot = remote.snapshot;
      if (remoteSnapshot == null) {
        toSend = local.copyWith(
          devices: {
            local.deviceId: DeviceInfo(name: local.deviceName, lastSyncAt: now),
          },
        );
        changed = true;
      } else {
        final result = merge(local, remoteSnapshot, now: now);
        await repo.apply(result);
        toSend = result.merged;
        changed = result.remoteChanged;
        counts = result.counts;
        warnings = result.warnings;
      }

      var version = remote.version;
      if (changed) {
        try {
          version = await transport.push(
            toSend,
            expectedVersion: remote.version,
          );
        } on VersionConflict {
          if (attempt == maxAttempts) rethrow;
          continue; // outro aparelho gravou no meio: refaz com o novo
        }
      }
      // Só o que não mudou depois de lido sai de "pendente".
      await repo.markClean(toSend);
      // A versão só é gravada depois dos anexos: se uma imagem falhar, o
      // próximo ciclo não é pulado e tenta de novo.
      final media = await _syncAttachments(toSend);
      await saveVersion(version!);
      return SyncRun(
        skipped: false,
        counts: counts,
        pushed: changed,
        warnings: warnings,
        attachmentsUploaded: media.uploaded,
        attachmentsDownloaded: media.downloaded,
      );
    }
    throw const VersionConflict();
  }

  /// Troca os dados locais pelos da nuvem (aparelho inativo há muito tempo,
  /// ou "usar só os da nuvem" ao conectar). Quem chama faz o backup antes.
  Future<void> replaceWithRemote() async {
    final remote = await transport.fetch();
    final snapshot = remote.snapshot;
    if (snapshot == null) return;
    final upgraded = upgradeSnapshot(snapshot);
    await repo.replaceAll(upgraded, markDirty: false);
    // Registra este aparelho como em dia (senão continuaria "inativo").
    final now = clock();
    final id = await repo.deviceId();
    final version = await transport.push(
      upgraded.copyWith(
        generatedAt: now,
        devices: {
          ...upgraded.devices,
          id: DeviceInfo(name: await repo.deviceName(), lastSyncAt: now),
        },
      ),
      expectedVersion: remote.version,
    );
    await _syncAttachments(upgraded);
    await saveVersion(version);
  }

  /// Existe snapshot na nuvem? (primeira conexão)
  Future<bool> remoteExists() async => await transport.version() != null;
}
