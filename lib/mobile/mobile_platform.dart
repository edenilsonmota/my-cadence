import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/platform/app_platform.dart';
import '../app/router.dart';
import '../features/tasks/alarms.dart';
import '../features/tasks/daily_reminders_providers.dart';
import 'home_widgets/home_widget_sync.dart';
import 'mobile_shell.dart';
import 'settings/alarm_diagnostics_page.dart';
import 'settings/nav_bar_settings_page.dart';
import 'share/share_payload.dart';
import 'share/share_receive_page.dart';

/// O celular: barra embaixo, alarmes do sistema, widgets e "Compartilhar".
class MobilePlatform extends AppPlatform {
  const MobilePlatform();

  @override
  Set<PlatformFeature> get features => const {
    PlatformFeature.navBar,
    PlatformFeature.alarmDiagnostics,
    PlatformFeature.updates,
    PlatformFeature.handheld,
  };

  @override
  Widget tabShell(StatefulNavigationShell shell) =>
      AppShell(navigationShell: shell);

  @override
  List<RouteBase> routes(GlobalKey<NavigatorState> overlay) => [
    GoRoute(
      path: Routes.navBarSettings,
      parentNavigatorKey: overlay,
      builder: (_, _) => const NavBarSettingsPage(),
    ),
    GoRoute(
      path: Routes.alarmDiagnostics,
      parentNavigatorKey: overlay,
      builder: (_, _) => const AlarmDiagnosticsPage(),
    ),
    GoRoute(
      path: Routes.share,
      parentNavigatorKey: overlay,
      builder: (_, state) {
        final payload = state.extra is SharedTextPayload
            ? state.extra! as SharedTextPayload
            : const SharedTextPayload(text: '');
        return ShareReceivePage(payload: payload);
      },
    ),
  ];

  /// Reconcilia os lembretes com o que está agendado no sistema: uma ação de
  /// notificação pode ter mudado algo por outra engine.
  @override
  void onResume(WidgetRef ref) {
    ref.read(alarmSyncProvider).reset();
    ref.read(dailyReminderSyncProvider).reset();
    ref.read(homeWidgetSyncProvider).reset();
    ref.invalidate(alarmDiagnosticsProvider);
  }
}
