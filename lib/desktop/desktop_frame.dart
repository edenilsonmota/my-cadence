import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/l10n/l10n.dart';
import '../app/nav_tabs.dart';
import '../app/nav_tabs_providers.dart';
import '../app/router.dart';
import '../app/theme/app_theme.dart';
import '../features/calendar/calendar_providers.dart';
import '../features/sync/presentation/account_card.dart';
import '../features/tasks/task_providers.dart';
import 'focus_panel.dart';

/// Encerra o app de vez (definido na abertura).
final quitAppProvider = Provider<Future<void> Function()>((ref) => () async {});

/// Moldura do computador: menu lateral sempre à vista, a tela ao lado e os
/// atalhos de teclado.
class DesktopFrame extends ConsumerWidget {
  const DesktopFrame({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  static const double sidebarWidth = 264;

  /// Nova tarefa com o dia da tela: hoje em Hoje, o dia aberto na Agenda.
  void _create(BuildContext context, WidgetRef ref) {
    if (location.startsWith('/tarefa/nova')) return;
    context.push(
      Routes.newTask(
        date: switch (location) {
          Routes.today => ref.read(todayProvider),
          Routes.agenda => ref.read(calendarDayProvider),
          _ => null,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    // No macOS os atalhos usam Command.
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    SingleActivator key(LogicalKeyboardKey k) =>
        SingleActivator(k, control: !mac, meta: mac);
    const digits = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
    ];

    Widget item(
      IconData icon,
      String label,
      String route, {
      IconData? activeIcon,
      String? shortcut,
    }) {
      final active = location == route;
      return SidebarItem(
        icon: active ? activeIcon ?? icon : icon,
        label: label,
        shortcut: shortcut,
        active: active,
        onTap: () => context.go(route),
      );
    }

    return CallbackShortcuts(
      bindings: {
        key(LogicalKeyboardKey.keyN): () => _create(context, ref),
        key(LogicalKeyboardKey.keyK): () {
          if (location != Routes.search) context.push(Routes.search);
        },
        key(LogicalKeyboardKey.comma): () => context.go(Routes.settings),
        key(LogicalKeyboardKey.keyQ): () => ref.read(quitAppProvider)(),
        for (final (i, tab) in NavTab.values.indexed)
          key(digits[i]): () => context.go(tab.tabRoute),
      },
      child: Focus(
        autofocus: true,
        child: Row(
          children: [
            Material(
              color: context.surfaces.tint,
              child: SizedBox(
                width: sidebarWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.all(space.md),
                        children: [
                          const AccountCard(),
                          SizedBox(height: space.md),
                          FilledButton.icon(
                            icon: const Icon(AppIcons.add),
                            label: Text(l10n.tasksNew),
                            onPressed: () => _create(context, ref),
                          ),
                          SizedBox(height: space.md),
                          for (final (i, tab) in NavTab.values.indexed)
                            item(
                              tab.icon,
                              tab.labelFor(l10n),
                              tab.tabRoute,
                              activeIcon: tab.activeIcon,
                              shortcut: '${mac ? '⌘' : 'Ctrl'} ${i + 1}',
                            ),
                          Padding(
                            padding: EdgeInsets.all(space.md),
                            child: const Divider(),
                          ),
                          item(
                            AppIcons.search,
                            l10n.actionSearch,
                            Routes.search,
                            shortcut: '${mac ? '⌘' : 'Ctrl'} K',
                          ),
                          item(
                            AppIcons.weekReview,
                            l10n.weekReviewShort,
                            Routes.weekReview,
                          ),
                          item(AppIcons.tag, l10n.navTags, Routes.tags),
                          item(AppIcons.delete, l10n.navTrash, Routes.trash),
                          item(
                            AppIcons.settings,
                            l10n.navSettings,
                            Routes.settings,
                          ),
                          if (kDebugMode)
                            item(
                              AppIcons.color,
                              l10n.navComponents,
                              Routes.devComponents,
                            ),
                        ],
                      ),
                    ),
                    if (location != NavTab.pomodoro.tabRoute)
                      const FocusPanel(),
                  ],
                ),
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Item do menu lateral fixo.
class SidebarItem extends StatelessWidget {
  const SidebarItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.shortcut,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool active;
  final String? shortcut;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? colors.surfaceContainerHighest : context.surfaces.tint,
        borderRadius: context.radius.mdAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: context.radius.mdAll,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: space.md,
              vertical: space.sm + space.xxs,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: AppIconSize.standard,
                  color: active ? colors.primary : colors.onSurfaceVariant,
                ),
                SizedBox(width: space.md),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                ),
                if (shortcut case final keys?)
                  ExcludeSemantics(
                    child: Text(
                      keys,
                      style: context.text.labelSmall!.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
