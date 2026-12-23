import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/theme_providers.dart';
import '../../data/providers.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/tab_scaffold.dart';

/// Ajustes → Tema e cor. A própria tela muda ao escolher.
class AppearanceSettingsPage extends ConsumerWidget {
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final settings = ref.watch(themeSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    return ListPage(
      title: l10n.settingsThemeAndColor,
      children: [
        SegmentRow<AppThemeMode>(
          options: [
            for (final mode in AppThemeMode.values) (mode, mode.labelFor(l10n)),
          ],
          selected: settings.mode,
          onSelected: (m) => repo.setString(themeModeSettingKey, m.name),
        ),
        SizedBox(height: space.sm),
        SwitchRow(
          label: l10n.settingsLightsOut,
          detail: settings.mode == AppThemeMode.light
              ? l10n.settingsLightsOutHintLight
              : l10n.settingsLightsOutHintDark,
          value: settings.lightsOut,
          onChanged: (v) => repo.setString(lightsOutSettingKey, '$v'),
        ),
        ListPageTitle(l10n.settingsColor),
        SizedBox(height: space.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final accent in AppAccentColor.values)
              _AccentDot(
                accent: accent,
                selected: accent == settings.accent,
                onTap: () => repo.setString(accentColorSettingKey, accent.name),
              ),
          ],
        ),
      ],
    );
  }
}

/// Bolinha selecionável da cor de destaque em Ajustes → Aparência.
class _AccentDot extends StatelessWidget {
  const _AccentDot({
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AppAccentColor accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = accent.labelFor(context.l10n);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.swatch,
              shape: BoxShape.circle,
              border: selected
                  ? Border.all(color: context.colors.onSurface, width: 2)
                  : null,
            ),
            child: selected
                ? Icon(
                    AppIcons.check,
                    color: accent.onSwatch,
                    size: AppIconSize.standard,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
