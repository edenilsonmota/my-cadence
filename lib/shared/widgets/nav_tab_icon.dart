import 'package:flutter/material.dart';

import '../../app/nav_tabs.dart';
import '../../app/nav_tabs_providers.dart';

/// Ícone de uma tela da navegação (barra inferior e menu lateral).
class NavTabIcon extends StatelessWidget {
  const NavTabIcon(this.tab, {this.active = false, super.key});

  final NavTab tab;
  final bool active;

  @override
  Widget build(BuildContext context) =>
      Icon(active ? tab.activeIcon : tab.icon);
}
