import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/ids.dart';

/// Esquema portátil salvo no JSON da página para anexos locais/sincronizados.
const cadenceAssetScheme = 'cadence-asset://';

final _safeNamePattern = RegExp(r'^[a-zA-Z0-9._-]+$');
final _assetRefPattern = RegExp(r'cadence-asset://([a-zA-Z0-9._-]+)');

/// Verdadeiro quando [src] referencia um anexo gerenciado pelo My Cadence.
bool isCadenceAsset(String src) => src.startsWith(cadenceAssetScheme);

/// Extrai o nome seguro do arquivo de `cadence-asset://<nome>` (ou `null`).
String? attachmentNameFromUrl(String url) {
  if (!isCadenceAsset(url)) return null;
  final name = url.substring(cadenceAssetScheme.length);
  if (name.isEmpty || name.contains('..') || !_safeNamePattern.hasMatch(name)) {
    return null;
  }
  return name;
}

/// Monta a URL lógica `cadence-asset://<fileName>`.
String cadenceAssetUrl(String fileName) => '$cadenceAssetScheme$fileName';

/// Todos os nomes de anexos referenciados em um JSON de página (ou texto).
Set<String> extractAttachmentNames(String content) => {
  for (final match in _assetRefPattern.allMatches(content))
    if (match.group(1) case final name? when !name.contains('..')) name,
};

/// Normaliza uma extensão de imagem conhecida (padrão `jpg`).
String normalizeImageExtension(String? raw) {
  final ext = (raw ?? '').toLowerCase().replaceFirst(RegExp(r'^\.'), '');
  return switch (ext) {
    'png' || 'webp' || 'gif' || 'jpg' || 'jpeg' => ext == 'jpeg' ? 'jpg' : ext,
    _ => 'jpg',
  };
}

/// Origem escolhida pelo usuário para anexar uma imagem.
enum ImagePickSource { camera, gallery }

typedef PickedImageData = ({Uint8List bytes, String extension});

typedef BookImagePicker = Future<PickedImageData?> Function(
  ImagePickSource source,
);

/// Captura pela câmera ou galeria com compressão (~1600 px, qualidade 80%).
Future<PickedImageData?> pickImageWithPlugin(ImagePickSource source) async {
  final picker = ImagePicker();
  final picked = await picker.pickImage(
    source: source == ImagePickSource.camera
        ? ImageSource.camera
        : ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 80,
  );
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  if (bytes.isEmpty) return null;
  final dot = picked.name.lastIndexOf('.');
  final rawExt = dot > 0 ? picked.name.substring(dot + 1) : 'jpg';
  return (bytes: bytes, extension: normalizeImageExtension(rawExt));
}

/// Pasta padrão de anexos do app (`<appDocumentsDir>/attachments`).
Future<Directory> defaultAttachmentsDir() async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}${Platform.pathSeparator}attachments');
  if (!dir.existsSync()) await dir.create(recursive: true);
  return dir;
}

/// Armazenamento local portátil de imagens/anexos dos Books.
class AttachmentStore {
  AttachmentStore(this._dirProvider);

  final Future<Directory> Function() _dirProvider;

  Future<Directory> _ensureDir() async {
    final dir = await _dirProvider();
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  /// Grava [bytes] com UUID v7 e devolve a URL lógica `cadence-asset://<id>.<ext>`.
  Future<String> saveBytes(Uint8List bytes, {String extension = 'jpg'}) async {
    final ext = normalizeImageExtension(extension);
    final name = '${newId()}.$ext';
    await writeLocal(name, bytes);
    return cadenceAssetUrl(name);
  }

  Future<File> fileFor(String name) async {
    if (name.isEmpty ||
        name.contains('..') ||
        !_safeNamePattern.hasMatch(name)) {
      throw ArgumentError.value(name, 'name', 'Nome de anexo inválido');
    }
    final dir = await _ensureDir();
    return File('${dir.path}${Platform.pathSeparator}$name');
  }

  /// Resolve `cadence-asset://<name>` para o arquivo local, se já existir.
  Future<File?> resolve(String url) async {
    final name = attachmentNameFromUrl(url);
    if (name == null) return null;
    final file = await fileFor(name);
    return file.existsSync() ? file : null;
  }

  Future<bool> hasLocal(String name) async =>
      (await fileFor(name)).existsSync();

  Future<void> writeLocal(String name, Uint8List bytes) async {
    final file = await fileFor(name);
    await file.writeAsBytes(bytes, flush: true);
  }

  Future<Uint8List?> readLocal(String name) async {
    final file = await fileFor(name);
    if (!file.existsSync()) return null;
    return file.readAsBytes();
  }

  /// Nomes de todos os anexos gravados localmente.
  Future<Set<String>> listLocalNames() async {
    final dir = await _ensureDir();
    final out = <String>{};
    await for (final entity in dir.list()) {
      if (entity is File) {
        final name = entity.uri.pathSegments.last;
        if (_safeNamePattern.hasMatch(name)) out.add(name);
      }
    }
    return out;
  }

  /// Remove arquivos locais que não estão em [keepNames]. Devolve quantos saíram.
  /// Com [modifiedBefore], poupa os gravados depois disso (imagem recém-inserida
  /// que a página ainda não salvou).
  Future<int> pruneUnused(
    Set<String> keepNames, {
    DateTime? modifiedBefore,
  }) async {
    final local = await listLocalNames();
    var removed = 0;
    for (final name in local) {
      if (!keepNames.contains(name)) {
        final file = await fileFor(name);
        if (file.existsSync() &&
            (modifiedBefore == null ||
                file.lastModifiedSync().isBefore(modifiedBefore))) {
          await file.delete();
          removed++;
        }
      }
    }
    return removed;
  }
}
