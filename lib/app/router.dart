import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/dates.dart';
import '../features/calendar/agenda_page.dart';
import '../features/dev/components_page.dart';
import '../features/pomodoro/pomodoro_page.dart';
import '../features/search/search_page.dart';
import '../features/settings/alarm_diagnostics_page.dart';
import '../features/settings/appearance_settings_page.dart';
import '../features/settings/nav_bar_settings_page.dart';
import '../features/settings/pomodoro_settings_page.dart';
import '../features/settings/reminder_settings_page.dart';
import '../features/settings/settings_page.dart';
import '../features/share/share_payload.dart';
import '../features/share/share_receive_page.dart';
import '../features/stats/stats_page.dart';
import '../features/tasks/routine_history_page.dart';
import '../features/tasks/tags_page.dart';
import '../features/tasks/task_draft.dart';
import '../features/tasks/task_page.dart';
import '../features/tasks/task_sheet.dart';
import '../features/tasks/tasks_page.dart';
import '../features/tasks/today_page.dart';
import '../features/trash/trash_page.dart';
import '../features/week/week_review_page.dart';
import 'nav_tabs.dart';
import 'nav_tabs_providers.dart';
import 'shell.dart';

/// Caminhos das rotas, para não espalhar strings pelo app.
abstract final class Routes {
  static const today = '/hoje';
  static const tasks = '/tarefas';
  static const agenda = '/agenda';
  static const stats = '/metricas';
  static const settings = '/ajustes';
  static const appearanceSettings = '/ajustes/aparencia';
  static const pomodoroSettings = '/ajustes/pomodoro';
  static const reminderSettings = '/ajustes/lembretes';
  static const navBarSettings = '/ajustes/barra';
  static const alarmDiagnostics = '/ajustes/alarmes';

  /// Catálogo de componentes (só em debug).
  static const devComponents = '/dev/componentes';
  static const search = '/busca';
  static const share = '/compartilhar';
  static const weekReview = '/semana';
  static const tags = '/tags';
  static const trash = '/lixeira';

  /// Hub da tarefa (também alvo dos deep links das notificações).
  static String task(String id) => '/tarefa/$id';
  static String editTask(String id) => '/tarefa/$id/editar';
  static String taskHistory(String id) => '/tarefa/$id/historico';

  static String pomodoro({String? taskId}) =>
      Uri(path: '/pomodoro', queryParameters: {'tarefa': ?taskId}).toString();

  /// Folha de nova tarefa, opcionalmente como subtarefa, com prazo hoje,
  /// com prazo num dia ([date], dia inteiro) ou começando num horário ([at]).
  static String newTask({
    String? parentId,
    bool dueToday = false,
    DateTime? date,
    DateTime? at,
    String? title,
  }) => Uri(
    path: '/tarefa/nova',
    queryParameters: {
      'pai': ?parentId,
      if (dueToday) 'prazo': 'hoje',
      if (date != null) 'data': _isoDate(date),
      if (at != null) 'inicio': '${_isoDate(at)}T${formatTime(at)}',
      'titulo': ?title,
    },
  ).toString();

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

final routerProvider = Provider<GoRouter>((ref) {
  final initialTabs = ref.read(initialNavTabsProvider);
  final router = buildRouter(initialLocation: initialTabs.first.tabRoute);
  ref.onDispose(router.dispose);
  return router;
});

Widget _pageForTab(NavTab tab) => switch (tab) {
  NavTab.today => const TodayPage(),
  NavTab.tasks => const TasksPage(),
  NavTab.agenda => const AgendaPage(),
  NavTab.pomodoro => const PomodoroPage(),
  NavTab.stats => const StatsPage(),
};

GoRouter buildRouter({String initialLocation = Routes.today}) {
  final rootKey = GlobalKey<NavigatorState>();

  StatefulShellBranch branch(NavTab tab) => StatefulShellBranch(
    routes: [GoRoute(path: tab.tabRoute, builder: (_, _) => _pageForTab(tab))],
  );

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [for (final tab in NavTab.values) branch(tab)],
      ),
      // Telas que ficaram fora da barra abrem por cima do shell pelo menu
      // lateral (ou via deep link/hub, no caso do Pomodoro com tarefa).
      for (final tab in NavTab.values)
        if (tab != NavTab.pomodoro)
          GoRoute(
            path: tab.overlayRoute,
            parentNavigatorKey: rootKey,
            builder: (_, _) => _pageForTab(tab),
          ),
      GoRoute(
        path: Routes.settings,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const SettingsPage(),
      ),
      GoRoute(
        path: Routes.appearanceSettings,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const AppearanceSettingsPage(),
      ),
      GoRoute(
        path: Routes.pomodoroSettings,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const PomodoroSettingsPage(),
      ),
      GoRoute(
        path: Routes.reminderSettings,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const ReminderSettingsPage(),
      ),
      GoRoute(
        path: Routes.navBarSettings,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const NavBarSettingsPage(),
      ),
      GoRoute(
        path: Routes.alarmDiagnostics,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const AlarmDiagnosticsPage(),
      ),
      if (kDebugMode)
        GoRoute(
          path: Routes.devComponents,
          parentNavigatorKey: rootKey,
          builder: (_, _) => const ComponentsPage(),
        ),
      GoRoute(
        path: Routes.weekReview,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const WeekReviewPage(),
      ),
      GoRoute(
        path: Routes.tags,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const TagsPage(),
      ),
      GoRoute(
        path: Routes.trash,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const TrashPage(),
      ),
      GoRoute(
        path: Routes.search,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const SearchPage(),
      ),
      GoRoute(
        path: Routes.share,
        parentNavigatorKey: rootKey,
        builder: (_, state) {
          final payload = state.extra is SharedTextPayload
              ? state.extra! as SharedTextPayload
              : const SharedTextPayload(text: '');
          return ShareReceivePage(payload: payload);
        },
      ),
      GoRoute(
        path: '/pomodoro',
        parentNavigatorKey: rootKey,
        builder: (_, state) =>
            PomodoroPage(taskId: state.uri.queryParameters['tarefa']),
      ),
      // Tarefas abrem por cima das abas. `nova` vem antes de
      // `:id` para não ser lida como id.
      GoRoute(
        path: '/tarefa/nova',
        parentNavigatorKey: rootKey,
        pageBuilder: (_, state) => TaskSheetPage(
          key: state.pageKey,
          child: TaskSheet(
            parentId: state.uri.queryParameters['pai'],
            dueToday: state.uri.queryParameters['prazo'] == 'hoje',
            date: DateTime.tryParse(state.uri.queryParameters['data'] ?? ''),
            startAt: DateTime.tryParse(
              state.uri.queryParameters['inicio'] ?? '',
            ),
            initialTitle: state.uri.queryParameters['titulo'],
            initialDraft: state.extra is TaskDraft
                ? state.extra! as TaskDraft
                : null,
          ),
        ),
      ),
      GoRoute(
        path: '/tarefa/:id',
        parentNavigatorKey: rootKey,
        builder: (_, state) => TaskPage(taskId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'editar',
            parentNavigatorKey: rootKey,
            pageBuilder: (_, state) => TaskSheetPage(
              key: state.pageKey,
              child: TaskSheet(taskId: state.pathParameters['id']),
            ),
          ),
          GoRoute(
            path: 'historico',
            parentNavigatorKey: rootKey,
            builder: (_, state) =>
                RoutineHistoryPage(taskId: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
}
