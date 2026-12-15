import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/features/books/book_markdown.dart';
import 'package:my_cadence/features/books/link_preview.dart';

void main() {
  test('extractYouTubeVideoId reconhece todos os formatos comuns', () {
    expect(
      extractYouTubeVideoId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
      'dQw4w9WgXcQ',
    );
    expect(
      extractYouTubeVideoId('https://youtu.be/dQw4w9WgXcQ?t=42'),
      'dQw4w9WgXcQ',
    );
    expect(
      extractYouTubeVideoId('https://youtube.com/shorts/dQw4w9WgXcQ'),
      'dQw4w9WgXcQ',
    );
    expect(
      extractYouTubeVideoId('https://m.youtube.com/watch?v=dQw4w9WgXcQ'),
      'dQw4w9WgXcQ',
    );
    expect(
      extractYouTubeVideoId('https://www.youtube.com/live/dQw4w9WgXcQ'),
      'dQw4w9WgXcQ',
    );
    expect(extractYouTubeVideoId('https://example.com/watch?v=123'), isNull);
    expect(extractYouTubeVideoId('não é link'), isNull);
  });

  test('normalizeLinkUrl acrescenta https e rejeita texto inválido', () {
    expect(
      normalizeLinkUrl('flutter.dev/docs')?.toString(),
      'https://flutter.dev/docs',
    );
    expect(
      normalizeLinkUrl('  https://dart.dev  ')?.toString(),
      'https://dart.dev',
    );
    expect(normalizeLinkUrl('sem espaco.com'), isNull);
    expect(normalizeLinkUrl('localhost'), isNull);
  });

  test('fallbackLinkCard gera capa do YouTube mesmo offline', () {
    final yt = fallbackLinkCard('https://youtu.be/dQw4w9WgXcQ');
    expect(yt.isYouTube, isTrue);
    expect(yt.videoId, 'dQw4w9WgXcQ');
    expect(yt.imageUrl, 'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg');

    final web = fallbackLinkCard('https://www.flutter.dev/docs');
    expect(web.isYouTube, isFalse);
    expect(web.siteName, 'flutter.dev');
    expect(web.title, 'flutter.dev');
  });

  test('parseYouTubeOEmbed extrai título, canal e miniatura', () {
    final data = parseYouTubeOEmbed(
      'https://youtu.be/dQw4w9WgXcQ',
      'dQw4w9WgXcQ',
      '{"title":"Aula de Cálculo","author_name":"Prof. Ana","thumbnail_url":"https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg"}',
    );
    expect(data.isYouTube, isTrue);
    expect(data.title, 'Aula de Cálculo');
    expect(data.author, 'Prof. Ana');
    expect(data.imageUrl, 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg');
  });

  test(
    'parseOpenGraphHtml lê og:*, entidades HTML e resolve imagem relativa',
    () {
      const html = '''
      <html>
        <head>
          <title>Fallback</title>
          <meta property="og:title" content="Guia &amp; Referência">
          <meta content='Resumo do artigo' property='og:description'>
          <meta property="og:site_name" content="Docs">
          <meta property="og:image" content="/img/cover.png">
        </head>
      </html>
    ''';
      final data = parseOpenGraphHtml('https://exemplo.dev/post/1', html);
      expect(data.isYouTube, isFalse);
      expect(data.title, 'Guia & Referência');
      expect(data.description, 'Resumo do artigo');
      expect(data.siteName, 'Docs');
      expect(data.imageUrl, 'https://exemplo.dev/img/cover.png');
    },
  );

  test('pageToMarkdown exporta link_card como link Markdown', () {
    final doc = Document(
      root: pageNode(
        children: [
          linkCardNode(
            const LinkCardData(
              url: 'https://youtu.be/dQw4w9WgXcQ',
              kind: 'youtube',
              title: 'Aula 01',
              siteName: 'YouTube',
              videoId: 'dQw4w9WgXcQ',
            ),
          ),
        ],
      ),
    );
    final md = pageToMarkdown('Notas', contentFromDocument(doc));
    expect(md, '# Notas\n\n[Aula 01](https://youtu.be/dQw4w9WgXcQ)\n');
  });
}
