import 'package:flutter/material.dart';

import '../app/l10n/l10n.dart';
import '../app/nav_tabs.dart';
import '../app/theme/app_theme.dart';
import '../shared/widgets/nav_tab_icon.dart';

/// Barra inferior do shell (e a prévia nos ajustes): as abas com o botão de
/// criar tarefa no meio.
class CadenceNavigationBar extends StatelessWidget {
  const CadenceNavigationBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onCreate,
    super.key,
  });

  final List<NavTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final space = context.space;
    final colors = context.colors;
    final middle = (tabs.length + 1) ~/ 2;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: space.sm, vertical: space.sm),
      child: Row(
        children: [
          for (final (i, tab) in tabs.indexed) ...[
            if (i == middle)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: space.sm),
                child: IconButton(
                  tooltip: l10n.tasksNew,
                  onPressed: onCreate,
                  icon: const Icon(AppIcons.add, size: AppIconSize.action),
                  style: IconButton.styleFrom(
                    fixedSize: const Size(60, 52),
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: context.radius.lgAll,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _Destination(
                tab: tab,
                label: tab.labelFor(l10n),
                selected: i == selectedIndex,
                onTap: () => onDestinationSelected(i),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.tab,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final NavTab tab;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: context.radius.lgAll,
        child: SizedBox(
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconTheme.merge(
                data: IconThemeData(
                  size: AppIconSize.action,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
                child: NavTabIcon(tab, active: selected),
              ),
              SizedBox(height: context.space.xs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: context.text.labelSmall!.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? colors.onSurface : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
