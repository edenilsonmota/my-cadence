import 'package:flutter/material.dart';

/// Tokens das superfícies que ficam sobre o conteúdo (barra, faixa do foco,
/// folhas e diálogos) e dos cartões: sólidas, sem desfoque nem degradê.
class AppSurfaces extends ThemeExtension<AppSurfaces> {
  const AppSurfaces({required this.tint, required this.border});

  factory AppSurfaces.of(ColorScheme c) => AppSurfaces(
    tint: c.surfaceContainerLow,
    border: c.outlineVariant.withValues(alpha: 0.6),
  );

  /// Fundo da superfície.
  final Color tint;

  /// Contorno fino de diálogos e menus.
  final Color border;

  @override
  AppSurfaces copyWith({Color? tint, Color? border}) =>
      AppSurfaces(tint: tint ?? this.tint, border: border ?? this.border);

  @override
  AppSurfaces lerp(AppSurfaces? other, double t) => other == null
      ? this
      : AppSurfaces(
          tint: Color.lerp(tint, other.tint, t)!,
          border: Color.lerp(border, other.border, t)!,
        );
}
