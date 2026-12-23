import 'package:flutter/widgets.dart';

import 'nav_tabs.dart';

/// Diz às telas que elas estão rodando como aba (e qual está ativa), e não
/// empilhadas por cima.
class ShellScope extends InheritedWidget {
  const ShellScope({
    required this.activeTab,
    required super.child,
    this.openMenu,
    super.key,
  });

  final NavTab activeTab;

  /// Abre o menu lateral. `null`: ele já está sempre visível, e a conta e o
  /// menu não aparecem no topo das telas.
  final VoidCallback? openMenu;

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  /// `true` se o widget está dentro de uma aba.
  static bool isTab(BuildContext context) => maybeOf(context) != null;

  /// Aba visível, ou `null` numa tela empilhada.
  static NavTab? activeTabOf(BuildContext context) =>
      maybeOf(context)?.activeTab;

  @override
  bool updateShouldNotify(ShellScope oldWidget) =>
      activeTab != oldWidget.activeTab ||
      (openMenu == null) != (oldWidget.openMenu == null);
}
