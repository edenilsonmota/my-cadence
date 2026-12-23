import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/calendar/calendar_providers.dart';
import '../features/pomodoro/pomodoro_mini_player.dart';
import '../features/tasks/task_providers.dart';
import '../features/update/update_widgets.dart';
import '../shared/widgets/app_drawer.dart';
import '../shared/widgets/cadence_navigation_bar.dart';
import 'nav_tabs.dart';
import 'nav_tabs_providers.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Escopo que informa às telas descendentes que elas estão rodando como aba
/// dentro do shell (e qual aba está ativa no momento).
class _ShellScope extends InheritedWidget {
  const _ShellScope({required this.activeTab, required super.child});

  final NavTab activeTab;

  @override
  bool updateShouldNotify(_ShellScope oldWidget) =>
      activeTab != oldWidget.activeTab;
}

/// Shell com a barra de navegação configurável (3 ou 4 abas). Cada tela mantém
/// a própria pilha enquanto está na barra.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  /// `true` se o widget está dentro de uma aba do shell (e não empilhado por
  /// cima dele).
  static bool isTab(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShellScope>() != null;

  /// Aba atualmente visível no shell, ou `null` fora do shell.
  static NavTab? activeTabOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShellScope>()?.activeTab;

  /// Abre o menu lateral. Ele é do shell, e não da aba, para cobrir a barra.
  static void openDrawer(BuildContext context) =>
      context.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  void _ensureActiveTabInBar(List<NavTab> tabs) {
    final activeTab = NavTab.values[widget.navigationShell.currentIndex];
    if (!tabs.contains(activeTab)) {
      widget.navigationShell.goBranch(tabs.first.index);
    }
  }

  /// Nova tarefa com o dia da aba: hoje em Hoje, o dia aberto na Agenda.
  void _create(NavTab tab) => context.push(
    Routes.newTask(
      date: switch (tab) {
        NavTab.today => ref.read(todayProvider),
        NavTab.agenda => ref.read(calendarDayProvider),
        _ => null,
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen<List<NavTab>>(navTabsProvider, (_, next) {
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        _ensureActiveTabInBar(next);
      }
    });

    final tabs = ref.watch(navTabsProvider);
    final activeTab = NavTab.values[widget.navigationShell.currentIndex];
    final selectedIndex = tabs.indexOf(activeTab);
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (isCurrent && selectedIndex == -1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          _ensureActiveTabInBar(ref.read(navTabsProvider));
        }
      });
    }

    return Scaffold(
      drawer: const AppDrawer(),
      body: _ShellScope(
        activeTab: activeTab,
        child: UpdateWatcher(child: widget.navigationShell),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (activeTab != NavTab.pomodoro) const PomodoroMiniPlayer(),
          Material(
            color: context.surfaces.tint,
            child: SafeArea(
              top: false,
              child: CadenceNavigationBar(
                tabs: tabs,
                selectedIndex: selectedIndex == -1 ? 0 : selectedIndex,
                onCreate: () => _create(activeTab),
                // Tocar de novo na aba ativa volta para a raiz dela.
                onDestinationSelected: (barIndex) {
                  final tab = tabs[barIndex];
                  widget.navigationShell.goBranch(
                    tab.index,
                    initialLocation:
                        tab.index == widget.navigationShell.currentIndex,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
