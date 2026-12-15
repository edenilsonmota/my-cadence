import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Prefixo salvo em `iconKey` quando o usuário escolhe um emoji (ex.: `emoji:💻`).
const emojiIconPrefix = 'emoji:';

/// Extrai o emoji de [iconKey], ou devolve `null` se for ícone Lucide ou vazio.
String? emojiFromIconKey(String? iconKey) {
  if (iconKey == null || !iconKey.startsWith(emojiIconPrefix)) return null;
  final value = iconKey.substring(emojiIconPrefix.length).trim();
  return value.isEmpty ? null : value;
}

/// Codifica um [emoji] no formato salvo em `iconKey`.
String iconKeyForEmoji(String emoji) => '$emojiIconPrefix$emoji';

/// Catálogo enxuto de emojis para diferenciar cadernos e páginas (estilo Notion).
const kBookEmojis = <String>[
  '💻',
  '🖥️',
  '📝',
  '📚',
  '📖',
  '🎲',
  '☕',
  '🐳',
  '🐘',
  '🐍',
  '🦀',
  '⚙️',
  '🛠️',
  '🟡',
  '🔴',
  '🟢',
  '🔵',
  '🟣',
  '📻',
  '🎧',
  '🧠',
  '🚀',
  '⚡',
  '🔥',
  '📌',
  '🗂️',
  '🎯',
  '💡',
  '✅',
  '📊',
  '🌐',
  '🔐',
  '🧪',
  '🎓',
  '💼',
  '🏠',
  '🎵',
  '🚗',
  '✝️',
  '🌱',
  '⭐',
  '❤️',
  '📋',
  '🔍',
];

/// Renderiza o ícone de um book ou página: emoji (quando `iconKey` começa com
/// `emoji:`) ou ícone do catálogo Lucide.
class BookIconWidget extends StatelessWidget {
  const BookIconWidget({
    required this.iconKey,
    this.fallback = AppIcons.page,
    this.color,
    this.size = AppIconSize.standard,
    super.key,
  });

  final String? iconKey;
  final IconData fallback;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final emoji = emojiFromIconKey(iconKey);
    if (emoji != null) {
      final style = size >= AppIconSize.feature
          ? context.text.headlineSmall
          : size >= AppIconSize.action
          ? context.text.titleLarge
          : size <= AppIconSize.meta
          ? context.text.bodyMedium
          : context.text.titleMedium;
      return SizedBox(
        width: size + 2,
        height: size + 2,
        child: Center(child: Text(emoji, style: style)),
      );
    }
    return Icon(
      AppIcons.of(iconKey, fallback: fallback),
      size: size,
      color: color ?? context.colors.onSurfaceVariant,
    );
  }
}
