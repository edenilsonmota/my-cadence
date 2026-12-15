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

  test(
    'extractPastedUrlFromTransaction detecta URL colada e ignora digitação',
    () async {
      final editor = EditorState.blank();
      final node = editor.document.root.children.first;

      // Colar URL em parágrafo vazio.
      final txPaste = editor.transaction
        ..insertText(node, 0, 'https://youtu.be/dQw4w9WgXcQ');
      await editor.apply(txPaste);
      final match = extractPastedUrlFromTransaction(txPaste);
      expect(match, isNotNull);
      expect(match!.path, [0]);
      expect(match.offset, 0);
      expect(match.length, 'https://youtu.be/dQw4w9WgXcQ'.length);
      expect(match.normalizedUrl, 'https://youtu.be/dQw4w9WgXcQ');

      // Colar URL depois de texto existente com espaços extras.
      final editor2 = EditorState(
        document: Document(
          root: pageNode(children: [paragraphNode(text: 'Veja:')]),
        ),
      );
      final node2 = editor2.document.root.children.first;
      final txAfter = editor2.transaction
        ..insertText(node2, 5, '  https://flutter.dev/docs  ');
      await editor2.apply(txAfter);
      final matchAfter = extractPastedUrlFromTransaction(txAfter);
      expect(matchAfter, isNotNull);
      expect(matchAfter!.offset, 7);
      expect(matchAfter.rawText, 'https://flutter.dev/docs');
      expect(matchAfter.normalizedUrl, 'https://flutter.dev/docs');

      // Digitar letra a letra ou texto com ponto não dispara.
      final editor3 = EditorState.blank();
      final node3 = editor3.document.root.children.first;
      final txChar = editor3.transaction..insertText(node3, 0, 'a');
      await editor3.apply(txChar);
      expect(extractPastedUrlFromTransaction(txChar), isNull);

      final txWord = editor3.transaction..insertText(node3, 1, 'arquivo.dart');
      await editor3.apply(txWord);
      expect(extractPastedUrlFromTransaction(txWord), isNull);

      // Inserção de bloco parágrafo inteiro via pasteCommand.
      final txInsert = editor3.transaction
        ..insertNode([1], paragraphNode(text: 'www.dart.dev/guides'));
      await editor3.apply(txInsert);
      final matchInsert = extractPastedUrlFromTransaction(txInsert);
      expect(matchInsert, isNotNull);
      expect(matchInsert!.normalizedUrl, 'https://www.dart.dev/guides');

      editor.dispose();
      editor2.dispose();
      editor3.dispose();
    },
  );

  test('LinkCardData preserva style compact e formatMentionLabel', () {
    final compact = fallbackLinkCard(
      'https://youtu.be/dQw4w9WgXcQ',
      fallbackTitle: 'Estruturas de Dados',
      style: LinkCardStyle.compact,
    );
    expect(compact.isCompact, isTrue);
    final roundTrip = LinkCardData.fromAttributes(compact.toAttributes());
    expect(roundTrip.isCompact, isTrue);
    expect(formatMentionLabel(roundTrip), '▶ Estruturas de Dados');

    final web = fallbackLinkCard(
      'https://dart.dev',
      fallbackTitle: 'Dart Docs',
    );
    expect(web.isCompact, isFalse);
    expect(formatMentionLabel(web), 'Dart Docs');
  });
}
