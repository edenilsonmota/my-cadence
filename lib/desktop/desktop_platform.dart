import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/nav_tabs.dart';
import '../app/platform/app_platform.dart';
import '../app/shell_scope.dart';
import '../features/tasks/alarms.dart';
import 'desktop_frame.dart';
import 'desktop_settings.dart';

/// O computador: menu lateral fixo, telas em coluna e ícone na barra.
class DesktopPlatform extends AppPlatform {
  const DesktopPlatform();

  /// Largura de leitura das telas que não aproveitam a janela toda.
  static const double columnWidth = 820;

  @override
  Set<PlatformFeature> get features => const {PlatformFeature.receiveFirst};

  @override
  Widget tabShell(StatefulNavigationShell shell) =>
      ShellScope(activeTab: NavTab.values[shell.currentIndex], child: shell);

  @override
  Widget Function(String location, Widget child) get frame =>
      (location, child) => DesktopFrame(location: location, child: child);

  @override
  Widget page(Widget child, {bool wide = false}) => wide
      ? child
      : Builder(
          builder: (context) => ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: columnWidth),
                child: child,
              ),
            ),
          ),
        );

  @override
  List<Widget> settingsRows(BuildContext context) => const [
    DesktopSettingsSection(),
  ];

  @override
  void onResume(WidgetRef ref) => ref.read(alarmSyncProvider).reset();
}
