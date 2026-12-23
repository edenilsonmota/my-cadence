import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

import 'components.dart';
import 'palette.dart';
import 'surfaces.dart';
import 'theme_settings.dart';
import 'tokens.dart';
import 'typography.dart';

export 'app_icons.dart';
export 'icon_catalog.dart';
export 'palette.dart';
export 'surfaces.dart';
export 'theme_settings.dart';
export 'tokens.dart';
export 'typography.dart';

/// Cor de marca (usada como padrão de referência).
const brandSeed = Color(0xFF4FD0AE);

/// Cor visual da bolinha no seletor de cor de destaque e do check sobre ela.
extension AppAccentSwatch on AppAccentColor {
  Color get swatch => Color(argb);

  Color get onSwatch => swatch.computeLuminance() > 0.4
      ? const Color(0xFF141418)
      : const Color(0xFFFFFFFF);
}

/// Constrói o tema claro, escuro neutro ou escuro "Lights out" (preto puro OLED
/// com alto contraste), aplicando [accent] apenas nos destaques e controles.
/// O fundo claro tem um leve tom do verde da marca; o escuro é cinza puro.
ThemeData buildTheme(
  Brightness brightness, {
  AppAccentColor accent = AppAccentColor.verde,
  bool lightsOut = false,
}) {
  final isDark = brightness == Brightness.dark;
  final highContrastDark = isDark && lightsOut;
  final hct = Hct.fromInt(accent.argb);
  Color hctTone(double chroma, double tone) =>
      Color(Hct.from(hct.hue, chroma, tone).toInt());

  final generated = ColorScheme.fromSeed(
    seedColor: accent.swatch,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    contrastLevel: highContrastDark ? 1.0 : 0.0,
  );

  final ColorScheme scheme;
  if (!isDark) {
    final primary = hctTone(math.max(hct.chroma, 48), 42);
    final container = hctTone(math.min(hct.chroma, 30), 90);
    final onContainer = hctTone(math.min(hct.chroma, 48), 22);
    scheme = generated.copyWith(
      primary: primary,
      onPrimary: const Color(0xFFFFFFFF),
      primaryContainer: container,
      onPrimaryContainer: onContainer,
      secondary: primary,
      onSecondary: const Color(0xFFFFFFFF),
      secondaryContainer: container,
      onSecondaryContainer: onContainer,
      surface: const Color(0xFFFFFFFF),
      surfaceDim: const Color(0xFFE9EFEC),
      surfaceBright: const Color(0xFFFFFFFF),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFF0F4F2),
      surfaceContainer: const Color(0xFFE9EFEC),
      surfaceContainerHigh: const Color(0xFFDFE7E3),
      surfaceContainerHighest: const Color(0xFFD5DFDA),
      onSurface: const Color(0xFF111917),
      onSurfaceVariant: const Color(0xFF53605B),
      outline: const Color(0xFF74827C),
      outlineVariant: const Color(0xFFCBD6D1),
      inverseSurface: const Color(0xFF1A201E),
      onInverseSurface: const Color(0xFFF1F5F3),
      inversePrimary: hctTone(math.max(hct.chroma, 52), 72),
    );
  } else if (highContrastDark) {
    final primary = hctTone(math.max(hct.chroma, 56), 74);
    final onPrimary = hctTone(math.min(hct.chroma, 36), 10);
    final container = hctTone(math.min(hct.chroma, 42), 20);
    final onContainer = hctTone(math.min(hct.chroma, 18), 96);
    scheme = generated.copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: container,
      onPrimaryContainer: onContainer,
      secondary: primary,
      onSecondary: onPrimary,
      secondaryContainer: container,
      onSecondaryContainer: onContainer,
      surface: const Color(0xFF000000),
      surfaceDim: const Color(0xFF000000),
      surfaceBright: const Color(0xFF222226),
      surfaceContainerLowest: const Color(0xFF000000),
      surfaceContainerLow: const Color(0xFF0A0A0C),
      surfaceContainer: const Color(0xFF121215),
      surfaceContainerHigh: const Color(0xFF1A1A1E),
      surfaceContainerHighest: const Color(0xFF242429),
      onSurface: const Color(0xFFFFFFFF),
      onSurfaceVariant: const Color(0xFFD4D4DC),
      outline: const Color(0xFF8E8E98),
      outlineVariant: const Color(0xFF34343C),
      inverseSurface: const Color(0xFFF5F5F8),
      onInverseSurface: const Color(0xFF121215),
      inversePrimary: hctTone(math.max(hct.chroma, 48), 40),
    );
  } else {
    final primary = hctTone(math.max(math.min(hct.chroma, 60), 44), 79);
    final onPrimary = hctTone(math.min(hct.chroma, 36), 12);
    final container = hctTone(math.min(hct.chroma, 38), 24);
    final onContainer = hctTone(math.min(hct.chroma, 22), 92);
    scheme = generated.copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: container,
      onPrimaryContainer: onContainer,
      secondary: primary,
      onSecondary: onPrimary,
      secondaryContainer: container,
      onSecondaryContainer: onContainer,
      surface: const Color(0xFF121212),
      surfaceDim: const Color(0xFF0E0E0E),
      surfaceBright: const Color(0xFF323232),
      surfaceContainerLowest: const Color(0xFF0C0C0C),
      surfaceContainerLow: const Color(0xFF1B1B1B),
      surfaceContainer: const Color(0xFF232323),
      surfaceContainerHigh: const Color(0xFF2B2B2B),
      surfaceContainerHighest: const Color(0xFF363636),
      onSurface: const Color(0xFFF3F3F3),
      onSurfaceVariant: const Color(0xFFABABAB),
      outline: const Color(0xFF7D7D7D),
      outlineVariant: const Color(0xFF343434),
      inverseSurface: const Color(0xFFF3F3F3),
      onInverseSurface: const Color(0xFF1B1B1B),
      inversePrimary: hctTone(math.max(hct.chroma, 48), 42),
    );
  }

  final base = ThemeData(colorScheme: scheme, fontFamily: AppFonts.ui);
  final typed = base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: base.textTheme.merge(buildTextTheme()),
    extensions: [
      const AppSpacing(),
      const AppRadius(),
      const AppMotion(),
      AppPalette.of(brightness, lightsOut: highContrastDark),
      AppTypography(color: scheme.onSurface, muted: scheme.onSurfaceVariant),
      AppSurfaces.of(scheme),
    ],
  );
  return applyComponentThemes(typed);
}

/// Atalhos para os tokens: `context.space.md`, `context.palette.of(...)`.
extension ThemeTokens on BuildContext {
  AppSpacing get space => Theme.of(this).extension<AppSpacing>()!;
  AppRadius get radius => Theme.of(this).extension<AppRadius>()!;
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
  AppTypography get type => Theme.of(this).extension<AppTypography>()!;
  AppSurfaces get surfaces => Theme.of(this).extension<AppSurfaces>()!;

  /// Durações já respeitando "remover animações" do sistema.
  AppMotion get motion =>
      Theme.of(this)
          .extension<AppMotion>()!
          .copyWith(reduced: MediaQuery.disableAnimationsOf(this));

  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}
