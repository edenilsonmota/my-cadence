import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../domain/snapshot.dart';

/// Backup manual: snapshot em JSON legível, ou `.zip` (`snapshot.json` +
/// `attachments/<nome>`) quando há imagens nos books.
abstract final class BackupFile {
  static const _snapshotEntry = 'snapshot.json';
  static const _attachmentsPrefix = 'attachments/';

  /// `my-cadence-backup-AAAA-MM-DD-HHmm.json` (ou `.zip`).
  static String name(DateTime now, {bool withAttachments = false}) {
    String two(int n) => n.toString().padLeft(2, '0');
    final ext = withAttachments ? 'zip' : 'json';
    return 'my-cadence-backup-${now.year}-${two(now.month)}-${two(now.day)}'
        '-${two(now.hour)}${two(now.minute)}.$ext';
  }

  static Uint8List encode(Snapshot snapshot) =>
      Uint8List.fromList(utf8.encode(snapshot.encode(pretty: true)));

  /// Empacota snapshot + anexos em um `.zip`.
  static Uint8List encodeArchive(
    Snapshot snapshot,
    Map<String, Uint8List> attachments,
  ) {
    final archive = Archive()
      ..addFile(ArchiveFile.bytes(_snapshotEntry, encode(snapshot)));
    for (final entry in attachments.entries) {
      archive.addFile(
        ArchiveFile.bytes('$_attachmentsPrefix${entry.key}', entry.value),
      );
    }
    return ZipEncoder().encodeBytes(archive);
  }

  static bool _isZip(Uint8List bytes) =>
      bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4B;

  /// Lê um backup `.json` ou `.zip` (devolve snapshot + anexos encontrados).
  static ({Snapshot snapshot, Map<String, Uint8List> attachments})
  decodeArchive(Uint8List bytes) {
    if (!_isZip(bytes)) {
      return (snapshot: decode(bytes), attachments: const {});
    }
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on Object {
      throw const SnapshotFormatException(
        'O arquivo de backup (.zip) está corrompido.',
      );
    }
    Uint8List? snapshotBytes;
    final attachments = <String, Uint8List>{};
    for (final file in archive.files) {
      if (!file.isFile) continue;
      if (file.name == _snapshotEntry) {
        snapshotBytes = Uint8List.fromList(file.content);
      } else if (file.name.startsWith(_attachmentsPrefix)) {
        final name = file.name.substring(_attachmentsPrefix.length);
        if (name.isNotEmpty && !name.contains('/') && !name.contains('..')) {
          attachments[name] = Uint8List.fromList(file.content);
        }
      }
    }
    if (snapshotBytes == null) {
      throw const SnapshotFormatException(
        'Este arquivo não é um backup do My Cadence.',
      );
    }
    return (snapshot: decode(snapshotBytes), attachments: attachments);
  }

  /// Lê o arquivo JSON; lança [SnapshotFormatException] com mensagem para a tela.
  static Snapshot decode(Uint8List bytes) {
    final String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const SnapshotFormatException('O arquivo não é um texto JSON.');
    }
    return Snapshot.decode(text);
  }
}

/// Cópias automáticas dos dados locais, feitas antes de substituir tudo.
/// Guarda as [keep] mais recentes numa pasta do app.
class LocalBackupStore {
  LocalBackupStore(this.directory, {this.keep = 5});

  final Directory directory;
  final int keep;

  Future<File> save(Snapshot snapshot, DateTime now) async {
    await directory.create(recursive: true);
    final file = File('${directory.path}/${BackupFile.name(now)}');
    await file.writeAsBytes(BackupFile.encode(snapshot), flush: true);
    final all = await list();
    for (final old in all.skip(keep)) {
      await old.delete();
    }
    return file;
  }

  /// Cópias existentes, da mais nova para a mais antiga.
  Future<List<File>> list() async {
    if (!await directory.exists()) return [];
    final files = [
      await for (final f in directory.list())
        if (f is File && f.path.endsWith('.json')) f,
    ]..sort((a, b) => b.path.compareTo(a.path));
    return files;
  }
}
