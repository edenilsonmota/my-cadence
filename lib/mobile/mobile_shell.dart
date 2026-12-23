import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/nav_tabs.dart';
import '../app/nav_tabs_providers.dart';
import '../app/router.dart';
import '../app/shell_scope.dart';
import '../app/theme/app_theme.dart';
import '../features/calendar/calendar_providers.dart';
import '../features/pomodoro/pomodoro_mini_player.dart';
import '../features/tasks/task_providers.dart';
import '../features/update/update_widgets.dart';
import 'app_drawer.dart';
import 'cadence_navigation_bar.dart';

/// Shell com a barra de navegação configurável (3 ou 4 abas). Cada tela mantém
/// a própria pilha enquanto está na barra.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _scaffold = GlobalKey<ScaffoldState>();

  void _ensureActiveTabInBar(List<NavTab> tabs) {
    final activeTab = NavTab.values[widget.navigationShell.currentIndex];
    if (!tabs.contains(activeTab)) {
      widget.navigationShell.goBranch(tabs.first.index);
    }
  }

  /// Nova tarefa com o dia da aba: hoje em Tarefas, o dia aberto na Agenda.
  void _create(NavTab tab) => context.push(
    Routes.newTask(
      date: switch (tab) {
        NavTab.tasks => ref.read(todayProvider),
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
      // O menu é do shell, e não da aba, para cobrir a barra.
      key: _scaffold,
      drawer: const AppDrawer(),
      body: ShellScope(
        activeTab: activeTab,
        openMenu: () => _scaffold.currentState?.openDrawer(),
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
