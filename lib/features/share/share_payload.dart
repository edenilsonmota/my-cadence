/// Extração pura de título e corpo a partir de texto/link compartilhado de
/// outro app (sem Flutter).
library;

/// Conteúdo recebido do sistema via `ACTION_SEND` (`text/plain`).
class SharedTextPayload {
  const SharedTextPayload({required this.text, this.subject});

  final String text;
  final String? subject;

  static SharedTextPayload? tryFromMap(Object? raw) {
    if (raw is! Map) return null;
    final text = (raw['text'] as String?)?.trim() ?? '';
    if (text.isEmpty) return null;
    final subject = (raw['subject'] as String?)?.trim();
    return SharedTextPayload(
      text: text,
      subject: subject == null || subject.isEmpty ? null : subject,
    );
  }
}

/// Sugestão inicial de título e corpo/notas para preencher tarefa, card ou nota.
class ParsedSharedText {
  const ParsedSharedText({required this.title, required this.body});

  final String title;
  final String body;
}

/// Separa o texto compartilhado em um título curto e o restante do corpo.
///
/// - Se vier [SharedTextPayload.subject] (ex.: título da página no navegador),
///   ele vira o título e o texto inteiro fica no corpo.
/// - Sem assunto e com várias linhas: a primeira linha não vazia vira título
///   (até 80 caracteres) e as demais vão para o corpo.
/// - Linha única: vai para o título (truncada se muito longa; se truncada, o
///   texto completo permanece no corpo para não perder nada).
ParsedSharedText parseSharedText(SharedTextPayload payload) {
  const maxTitle = 80;
  final text = payload.text.trim();
  final subject = payload.subject?.trim();

  if (subject != null && subject.isNotEmpty) {
    return ParsedSharedText(
      title: _clamp(subject, maxTitle),
      body: text == subject ? '' : text,
    );
  }

  final lines = text
      .split(RegExp(r'\r?\n'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.isEmpty) {
    return const ParsedSharedText(title: '', body: '');
  }
  if (lines.length == 1) {
    final single = lines.single;
    if (single.length <= maxTitle) {
      return ParsedSharedText(title: single, body: '');
    }
    return ParsedSharedText(title: _clamp(single, maxTitle), body: single);
  }
  return ParsedSharedText(
    title: _clamp(lines.first, maxTitle),
    body: lines.skip(1).join('\n'),
  );
}

String _clamp(String value, int maxLength) {
  if (value.length <= maxLength) return value;
  return '${value.substring(0, maxLength - 1).trimRight()}…';
}
