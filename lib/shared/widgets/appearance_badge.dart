import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Ícone (ou emoji) num quadrado arredondado com o fundo suave da cor.
class AppearanceBadge extends StatelessWidget {
  const AppearanceBadge({
    required this.colorKey,
    required this.icon,
    this.emoji,
    this.size = AppIconSize.action,
    super.key,
  });

  final String? colorKey;
  final IconData icon;
  final String? emoji;

  /// Tamanho do ícone; o quadrado tem 1,75× isso.
  final double size;

  @override
  Widget build(BuildContext context) {
    final tones = context.palette.byName(colorKey);
    final box = size * 1.75;
    final emojiStyle = size >= AppIconSize.feature
        ? context.text.headlineSmall
        : size >= AppIconSize.action
        ? context.text.titleLarge
        : context.text.titleMedium;
    return Container(
      width: box,
      height: box,
      decoration: BoxDecoration(
        color: tones.tint,
        borderRadius: BorderRadius.circular(box * 0.3),
      ),
      child: Center(
        child: emoji != null
            ? Text(emoji!, style: emojiStyle)
            : Icon(icon, size: size, color: tones.onTint),
      ),
    );
  }
}
