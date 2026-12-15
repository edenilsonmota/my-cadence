import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:http/http.dart' as http;

/// Chaves de atributos do bloco `link_card`.
abstract final class LinkCardBlockKeys {
  static const String type = 'link_card';
  static const String url = 'url';
  static const String kind = 'kind';
  static const String style = 'style';
  static const String title = 'title';
  static const String description = 'description';
  static const String siteName = 'siteName';
  static const String author = 'author';
  static const String imageUrl = 'imageUrl';
  static const String videoId = 'videoId';
}

/// Estilos visuais do bloco `link_card`.
abstract final class LinkCardStyle {
  static const String large = 'large';
  static const String compact = 'compact';
}

/// Metadados de um card de link salvos direto no JSON do bloco (offline-first).
class LinkCardData {
  const LinkCardData({
    required this.url,
    required this.kind,
    required this.title,
    this.style = LinkCardStyle.large,
    this.description = '',
    this.siteName = '',
    this.author = '',
    this.imageUrl,
    this.videoId,
  });

  factory LinkCardData.fromAttributes(Map<String, dynamic> attrs) {
    final url = (attrs[LinkCardBlockKeys.url] as String?) ?? '';
    final videoId = attrs[LinkCardBlockKeys.videoId] as String?;
    final kind =
        (attrs[LinkCardBlockKeys.kind] as String?) ??
        (videoId != null ? 'youtube' : 'web');
    final rawStyle = attrs[LinkCardBlockKeys.style] as String?;
    final style = rawStyle == LinkCardStyle.compact
        ? LinkCardStyle.compact
        : LinkCardStyle.large;
    final title = (attrs[LinkCardBlockKeys.title] as String?) ?? url;
    return LinkCardData(
      url: url,
      kind: kind,
      style: style,
      title: title.isEmpty ? url : title,
      description: (attrs[LinkCardBlockKeys.description] as String?) ?? '',
      siteName: (attrs[LinkCardBlockKeys.siteName] as String?) ?? '',
      author: (attrs[LinkCardBlockKeys.author] as String?) ?? '',
      imageUrl: attrs[LinkCardBlockKeys.imageUrl] as String?,
      videoId: videoId,
    );
  }

  final String url;

  /// `'youtube'` ou `'web'`.
  final String kind;

  /// `'large'` (capa grande) ou `'compact'` (capa pequena).
  final String style;
  final String title;
  final String description;
  final String siteName;
  final String author;
  final String? imageUrl;
  final String? videoId;

  bool get isYouTube => kind == 'youtube';
  bool get isCompact => style == LinkCardStyle.compact;

  LinkCardData copyWith({String? style}) => LinkCardData(
    url: url,
    kind: kind,
    style: style ?? this.style,
    title: title,
    description: description,
    siteName: siteName,
    author: author,
    imageUrl: imageUrl,
    videoId: videoId,
  );

  Map<String, Object?> toAttributes() => {
    LinkCardBlockKeys.url: url,
    LinkCardBlockKeys.kind: kind,
    LinkCardBlockKeys.style: style,
    LinkCardBlockKeys.title: title,
    if (description.isNotEmpty) LinkCardBlockKeys.description: description,
    if (siteName.isNotEmpty) LinkCardBlockKeys.siteName: siteName,
    if (author.isNotEmpty) LinkCardBlockKeys.author: author,
    if (imageUrl != null && imageUrl!.isNotEmpty)
      LinkCardBlockKeys.imageUrl: imageUrl,
    if (videoId != null && videoId!.isNotEmpty)
      LinkCardBlockKeys.videoId: videoId,
  };
}

/// Cria um nó `link_card` a partir de [data].
Node linkCardNode(LinkCardData data) =>
    Node(type: LinkCardBlockKeys.type, attributes: data.toAttributes());

/// Exporta blocos `link_card` para Markdown padrão `[Título](url)`.
class LinkCardNodeParser extends NodeParser {
  const LinkCardNodeParser();

  @override
  String get id => LinkCardBlockKeys.type;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final data = LinkCardData.fromAttributes(node.attributes);
    if (data.url.isEmpty) return '';
    final label = data.title.isEmpty ? data.url : data.title;
    return '[$label](${data.url})\n';
  }
}

/// Normaliza uma URL digitada/colada (aceita sem esquema se parecer domínio).
Uri? normalizeLinkUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.contains(RegExp(r'\s'))) return null;
  final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+\-.]*://').hasMatch(trimmed);
  final candidate = hasScheme ? trimmed : 'https://$trimmed';
  final uri = Uri.tryParse(candidate);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    return null;
  }
  if (!uri.hasAuthority || !uri.host.contains('.')) return null;
  return uri;
}

final _videoIdPattern = RegExp(r'^[a-zA-Z0-9_-]{11}$');

/// Extrai o ID de um vídeo do YouTube em qualquer formato comum (`watch`,
/// `youtu.be`, `shorts`, `embed`, `live`, `m.youtube.com`).
String? extractYouTubeVideoId(String url) {
  final uri = normalizeLinkUrl(url);
  if (uri == null) return null;
  final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
  String? id;
  if (host == 'youtu.be') {
    id = uri.pathSegments.firstOrNull;
  } else if (host == 'youtube.com' ||
      host == 'm.youtube.com' ||
      host == 'music.youtube.com' ||
      host == 'youtube-nocookie.com') {
    final segs = uri.pathSegments;
    if (segs.isNotEmpty && segs.first == 'watch') {
      id = uri.queryParameters['v'];
    } else if (segs.length >= 2 &&
        (segs.first == 'shorts' ||
            segs.first == 'embed' ||
            segs.first == 'live' ||
            segs.first == 'v')) {
      id = segs[1];
    }
  }
  if (id != null && _videoIdPattern.hasMatch(id)) return id;
  return null;
}

/// Capa padrão de um vídeo do YouTube pelo [videoId].
String youtubeThumbnailUrl(String videoId) =>
    'https://img.youtube.com/vi/$videoId/hqdefault.jpg';

/// Card imediato (funciona totalmente offline, inclusive com capa do YouTube).
LinkCardData fallbackLinkCard(
  String url, {
  String? fallbackTitle,
  String style = LinkCardStyle.large,
}) {
  final uri = normalizeLinkUrl(url);
  final normalized = uri?.toString() ?? url.trim();
  final videoId = extractYouTubeVideoId(normalized);
  if (videoId != null) {
    return LinkCardData(
      url: normalized,
      kind: 'youtube',
      style: style,
      title: (fallbackTitle != null && fallbackTitle.trim().isNotEmpty)
          ? fallbackTitle.trim()
          : 'YouTube',
      siteName: 'YouTube',
      imageUrl: youtubeThumbnailUrl(videoId),
      videoId: videoId,
    );
  }
  final host = (uri?.host ?? normalized).replaceFirst(RegExp(r'^www\.'), '');
  return LinkCardData(
    url: normalized,
    kind: 'web',
    style: style,
    title: (fallbackTitle != null && fallbackTitle.trim().isNotEmpty)
        ? fallbackTitle.trim()
        : host,
    siteName: host,
  );
}

/// Rótulo compacto usado quando o usuário escolhe inserir o link como menção.
String formatMentionLabel(LinkCardData data) {
  final title = data.title.trim().isEmpty ? data.url : data.title.trim();
  return data.isYouTube ? '▶ $title' : title;
}

/// Resultado de detecção automática de uma URL colada no editor.
typedef PastedUrlMatch = ({
  Path path,
  int offset,
  int length,
  String rawText,
  String normalizedUrl,
});

final _explicitUrlPrefix = RegExp(
  r'^(?:https?://|www\.)',
  caseSensitive: false,
);

PastedUrlMatch? _matchPastedUrl(Path path, int offset, String raw) {
  final trimmed = raw.trim();
  if (trimmed.length < 8 || !_explicitUrlPrefix.hasMatch(trimmed)) return null;
  final uri = normalizeLinkUrl(trimmed);
  if (uri == null) return null;
  final leadingSpaces = raw.length - raw.trimLeft().length;
  return (
    path: path,
    offset: offset + leadingSpaces,
    length: trimmed.length,
    rawText: trimmed,
    normalizedUrl: uri.toString(),
  );
}

String? _plainTextFromDeltaAttr(Object? raw) {
  if (raw == null) return '';
  if (raw is List) {
    return Delta.fromJson(raw).toPlainText();
  }
  return null;
}

/// Detecta se [transaction] representa uma URL colada (pelo teclado do sistema
/// ou pelo menu Colar do editor). Ignora digitação letra a letra e texto comum.
PastedUrlMatch? extractPastedUrlFromTransaction(Transaction transaction) {
  if (transaction.operations.isEmpty) return null;

  for (final op in transaction.operations) {
    if (op is UpdateOperation) {
      if (!op.attributes.containsKey(blockComponentDelta)) continue;
      final newText = _plainTextFromDeltaAttr(
        op.attributes[blockComponentDelta],
      );
      final oldText = _plainTextFromDeltaAttr(
        op.oldAttributes[blockComponentDelta],
      );
      if (newText == null ||
          oldText == null ||
          newText.length <= oldText.length) {
        continue;
      }
      var prefix = 0;
      while (prefix < oldText.length &&
          prefix < newText.length &&
          oldText.codeUnitAt(prefix) == newText.codeUnitAt(prefix)) {
        prefix++;
      }
      var suffix = 0;
      while (suffix < oldText.length - prefix &&
          suffix < newText.length - prefix &&
          oldText.codeUnitAt(oldText.length - 1 - suffix) ==
              newText.codeUnitAt(newText.length - 1 - suffix)) {
        suffix++;
      }
      final inserted = newText.substring(prefix, newText.length - suffix);
      final matched = _matchPastedUrl(op.path, prefix, inserted);
      if (matched != null) return matched;
    } else if (op is UpdateTextOperation) {
      var offset = 0;
      TextInsert? insertOp;
      var insertOffset = 0;
      var insertCount = 0;
      for (final deltaOp in op.delta) {
        if (deltaOp is TextRetain) {
          offset += deltaOp.length;
        } else if (deltaOp is TextInsert) {
          insertCount++;
          insertOp = deltaOp;
          insertOffset = offset;
          offset += deltaOp.length;
        }
      }
      if (insertCount == 1 && insertOp != null) {
        final matched = _matchPastedUrl(op.path, insertOffset, insertOp.text);
        if (matched != null) return matched;
      }
    } else if (op is InsertOperation && op.nodes.length == 1) {
      final node = op.nodes.first;
      final delta = node.delta;
      if (node.type == ParagraphBlockKeys.type && delta != null) {
        final matched = _matchPastedUrl(op.path, 0, delta.toPlainText());
        if (matched != null) return matched;
      }
    }
  }
  return null;
}

/// Interpreta o JSON do endpoint público `youtube.com/oembed`.
LinkCardData parseYouTubeOEmbed(String url, String videoId, String jsonBody) {
  final map = (jsonDecode(jsonBody) as Map).cast<String, Object?>();
  final title = (map['title'] as String?)?.trim() ?? '';
  final author = (map['author_name'] as String?)?.trim() ?? '';
  final thumb =
      (map['thumbnail_url'] as String?)?.trim() ?? youtubeThumbnailUrl(videoId);
  return LinkCardData(
    url: url,
    kind: 'youtube',
    title: title.isEmpty ? 'YouTube' : title,
    siteName: 'YouTube',
    author: author,
    imageUrl: thumb.isEmpty ? youtubeThumbnailUrl(videoId) : thumb,
    videoId: videoId,
  );
}

final _metaTag = RegExp(r'<meta\s+[^>]+>', caseSensitive: false);
final _attrPattern = RegExp(
  r'''([a-zA-Z_:][-a-zA-Z0-9_:.]*)\s*=\s*(?:"([^"]*)"|'([^']*)')''',
);
final _titleTag = RegExp(
  r'<title[^>]*>(.*?)</title>',
  caseSensitive: false,
  dotAll: true,
);

String _decodeEntities(String input) => input
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Extrai metadados Open Graph (`og:*`) e `<title>` de um trecho de HTML.
LinkCardData parseOpenGraphHtml(String url, String html) {
  final meta = <String, String>{};
  for (final match in _metaTag.allMatches(html)) {
    final tag = match.group(0)!;
    String? key;
    String? content;
    for (final attr in _attrPattern.allMatches(tag)) {
      final name = attr.group(1)!.toLowerCase();
      final value = attr.group(2) ?? attr.group(3) ?? '';
      if (name == 'property' || name == 'name') {
        key = value.toLowerCase().trim();
      } else if (name == 'content') {
        content = value;
      }
    }
    if (key != null && content != null && content.trim().isNotEmpty) {
      meta.putIfAbsent(key, () => _decodeEntities(content!));
    }
  }

  final fallback = fallbackLinkCard(url);
  final rawTitle =
      meta['og:title'] ??
      meta['twitter:title'] ??
      _decodeEntities(_titleTag.firstMatch(html)?.group(1) ?? '');
  final description =
      meta['og:description'] ??
      meta['twitter:description'] ??
      meta['description'] ??
      '';
  final siteName = meta['og:site_name'] ?? fallback.siteName;
  final rawImage = meta['og:image'] ?? meta['twitter:image'];
  String? resolvedImage;
  if (rawImage != null && rawImage.isNotEmpty) {
    final base = Uri.tryParse(url);
    final resolved = base?.resolve(rawImage);
    if (resolved != null &&
        (resolved.scheme == 'http' || resolved.scheme == 'https')) {
      resolvedImage = resolved.toString();
    }
  }

  return LinkCardData(
    url: fallback.url,
    kind: 'web',
    title: rawTitle.isEmpty ? fallback.title : rawTitle,
    description: description,
    siteName: siteName.isEmpty ? fallback.siteName : siteName,
    imageUrl: resolvedImage,
  );
}

/// Busca metadados do link (YouTube via oEmbed público ou HTML Open Graph).
/// Em caso de erro ou offline, devolve [fallbackLinkCard] sem lançar exceção.
Future<LinkCardData> fetchLinkPreview(String url, {http.Client? client}) async {
  final uri = normalizeLinkUrl(url);
  if (uri == null) return fallbackLinkCard(url);
  final normalized = uri.toString();
  final videoId = extractYouTubeVideoId(normalized);
  final ownClient = client == null;
  final httpClient = client ?? http.Client();
  try {
    if (videoId != null) {
      final oembed = Uri.https('www.youtube.com', '/oembed', {
        'url': 'https://www.youtube.com/watch?v=$videoId',
        'format': 'json',
      });
      final res = await httpClient
          .get(oembed, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        return parseYouTubeOEmbed(normalized, videoId, res.body);
      }
      return fallbackLinkCard(normalized);
    }

    final req = http.Request('GET', uri)
      ..headers['Accept'] = 'text/html,application/xhtml+xml'
      ..headers['User-Agent'] = 'MyCadence/1.0 (+https://github.com)';
    final streamed = await httpClient
        .send(req)
        .timeout(const Duration(seconds: 5));
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      return fallbackLinkCard(normalized);
    }
    final bytes = <int>[];
    const maxBytes = 65536;
    await for (final chunk in streamed.stream.timeout(
      const Duration(seconds: 5),
    )) {
      bytes.addAll(chunk);
      if (bytes.length >= maxBytes) break;
    }
    final html = utf8.decode(bytes, allowMalformed: true);
    return parseOpenGraphHtml(normalized, html);
  } on Object {
    return fallbackLinkCard(normalized);
  } finally {
    if (ownClient) httpClient.close();
  }
}
