import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/l10n.dart';
import '../../app/nav_tabs.dart';
import '../../app/nav_tabs_providers.dart';
import '../../app/theme/app_theme.dart';
import '../../data/providers.dart';
import '../../shared/widgets/cadence_navigation_bar.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/nav_tab_icon.dart';
import '../../shared/widgets/tab_scaffold.dart';

/// Ajustes → Barra de navegação: escolhe quais telas ficam na barra (3 ou 4),
/// em qual ordem, com prévia ao vivo e opção de restaurar o padrão.
class NavBarSettingsPage extends ConsumerStatefulWidget {
  const NavBarSettingsPage({super.key});

  @override
  ConsumerState<NavBarSettingsPage> createState() => _NavBarSettingsPageState();
}

class _NavBarSettingsPageState extends ConsumerState<NavBarSettingsPage> {
  List<NavTab>? _pending;
  int _previewIndex = 0;

  Future<void> _save(List<NavTab> next) async {
    setState(() => _pending = next);
    await ref
        .read(settingsRepositoryProvider)
        .setString(navTabsSettingKey, encodeNavTabs(next));
  }

  Future<void> _toggle(List<NavTab> current, NavTab tab) async {
    final next = toggleNavTab(current, tab);
    if (identical(next, current)) return;
    await _save(next);
  }

  Future<void> _reorder(List<NavTab> current, int from, int to) async {
    final next = reorderNavTabs(current, from, to);
    if (identical(next, current)) return;
    await _save(next);
  }

  @override
  Widget build(BuildContext context) {
    final fromDb = ref.watch(navTabsProvider);
    if (_pending != null && encodeNavTabs(_pending!) == encodeNavTabs(fromDb)) {
      _pending = null;
    }
    final tabs = _pending ?? fromDb;
    final extraTabs = drawerNavTabs(tabs);
    final atMin = tabs.length <= minNavTabs;
    final isDefault = isDefaultNavTabs(tabs);
    final previewSelected = _previewIndex.clamp(0, tabs.length - 1);
    final space = context.space;
    final colors = context.colors;
    final l10n = context.l10n;

    Widget row(NavTab tab, {int? index}) => RowFrame(
      key: ValueKey(tab),
      child: Row(
        children: [
          if (index != null) ...[
            ReorderableDragStartListener(
              index: index,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: space.md),
                child: Icon(
                  AppIcons.dragHandle,
                  size: AppIconSize.standard,
                  color: colors.onSurfaceVariant,
                  semanticLabel: l10n.navBarDragSemantics(tab.labelFor(l10n)),
                ),
              ),
            ),
            SizedBox(width: space.md),
          ],
          NavTabIcon(tab),
          SizedBox(width: space.md),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tab.labelFor(l10n), style: context.text.bodyLarge),
                if (index == null
                        ? l10n.navBarDrawerHint
                        : _activeSubtitle(l10n, index: index, atMin: atMin)
                    case final hint?)
                  Text(
                    hint,
                    style: context.text.bodySmall!.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: space.sm),
          Switch(
            value: index != null,
            onChanged: canToggleNavTab(tabs, tab)
                ? (_) => _toggle(tabs, tab)
                : null,
          ),
        ],
      ),
    );

    return ListPage(
      title: l10n.settingsNavBar,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: context.radius.lgAll,
            border: Border.all(color: colors.outlineVariant),
          ),
          child: CadenceNavigationBar(
            tabs: tabs,
            selectedIndex: previewSelected,
            onDestinationSelected: (i) => setState(() => _previewIndex = i),
            onCreate: () {},
          ),
        ),
        SizedBox(height: space.sm),
        Text(
          l10n.navBarHelper,
          style: context.text.bodyMedium!.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        ListPageTitle(
          l10n.navBarInBar,
          detail: l10n.navBarPreviewDetail(tabs.length, maxNavTabs),
        ),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) => _reorder(tabs, from, to),
          children: [
            for (final (index, tab) in tabs.indexed) row(tab, index: index),
          ],
        ),
        if (extraTabs.isNotEmpty) ListPageTitle(l10n.navBarInDrawer),
        for (final tab in extraTabs) row(tab),
        SizedBox(height: space.lg),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: isDefault ? null : () => _save(defaultNavTabs),
            icon: const Icon(AppIcons.undo),
            label: Text(l10n.navBarRestoreDefault),
          ),
        ),
      ],
    );
  }

  String? _activeSubtitle(
    AppLocalizations l10n, {
    required int index,
    required bool atMin,
  }) {
    if (index == 0 && atMin) return l10n.navBarInitialTabMin(minNavTabs);
    if (index == 0) return l10n.navBarInitialTab;
    if (atMin) return l10n.navBarMinLimit(minNavTabs);
    return null;
  }
}
