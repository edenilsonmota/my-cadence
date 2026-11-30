import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/features/share/share_payload.dart';

void main() {
  test('tryFromMap ignora payload vazio ou inválido', () {
    expect(SharedTextPayload.tryFromMap(null), isNull);
    expect(SharedTextPayload.tryFromMap({'text': '   '}), isNull);
    final p = SharedTextPayload.tryFromMap({
      'text': 'https://example.com',
      'subject': 'Artigo legal',
    });
    expect(p, isNotNull);
    expect(p!.subject, 'Artigo legal');
    expect(p.text, 'https://example.com');
  });

  test('parseSharedText usa assunto como título e texto no corpo', () {
    final parsed = parseSharedText(
      const SharedTextPayload(
        subject: 'Documentação Dart',
        text: 'https://dart.dev/guides',
      ),
    );
    expect(parsed.title, 'Documentação Dart');
    expect(parsed.body, 'https://dart.dev/guides');
  });

  test(
    'parseSharedText separa primeira linha do restante em texto multilinha',
    () {
      final parsed = parseSharedText(
        const SharedTextPayload(text: 'Comprar café\nMoído médio\nSem açúcar'),
      );
      expect(parsed.title, 'Comprar café');
      expect(parsed.body, 'Moído médio\nSem açúcar');
    },
  );

  test(
    'parseSharedText preserva texto longo completo no corpo ao truncar título',
    () {
      final longText = 'A' * 120;
      final parsed = parseSharedText(SharedTextPayload(text: longText));
      expect(parsed.title.length, 80);
      expect(parsed.title.endsWith('…'), isTrue);
      expect(parsed.body, longText);
    },
  );
}
