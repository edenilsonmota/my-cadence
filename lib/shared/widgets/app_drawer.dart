import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/nav_tabs.dart';
import '../../app/nav_tabs_providers.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../features/sync/presentation/account_card.dart';
import '../../features/update/update_providers.dart';

/// Menu lateral: a conta no topo, as telas que ficaram fora da barra de
/// navegação e Ajustes (e o catálogo de componentes em debug).
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final version = ref.watch(appVersionProvider).value;

    Widget item(IconData icon, String label, String route) => _DrawerItem(
      icon: icon,
      label: label,
      onTap: () {
        Navigator.of(context).pop();
        context.push(route);
      },
    );

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.all(space.md),
                children: [
                  const AccountCard(),
                  SizedBox(height: space.md),
                  for (final tab in drawerNavTabs(ref.watch(navTabsProvider)))
                    item(tab.icon, tab.labelFor(l10n), tab.overlayRoute),
                  item(
                    AppIcons.weekReview,
                    l10n.weekReviewShort,
                    Routes.weekReview,
                  ),
                  item(AppIcons.tag, l10n.navTags, Routes.tags),
                  item(AppIcons.delete, l10n.navTrash, Routes.trash),
                  Padding(
                    padding: EdgeInsets.all(space.md),
                    child: const Divider(),
                  ),
                  item(AppIcons.settings, l10n.navSettings, Routes.settings),
                  if (kDebugMode)
                    item(
                      AppIcons.color,
                      l10n.navComponents,
                      Routes.devComponents,
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(space.xl),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: context.radius.smAll,
                    child: Image.asset(
                      'assets/branding/logo.png',
                      width: 24,
                      height: 24,
                      excludeFromSemantics: true,
                    ),
                  ),
                  SizedBox(width: space.sm),
                  Expanded(
                    child: Text(
                      '${l10n.appTitle} ${version ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall!.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: context.radius.lgAll,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.space.md),
        child: Row(
          children: [
            Icon(
              icon,
              size: AppIconSize.action,
              color: context.colors.onSurfaceVariant,
            ),
            SizedBox(width: context.space.lg),
            Expanded(child: Text(label, style: context.text.titleMedium)),
          ],
        ),
      ),
    ),
  );
}
