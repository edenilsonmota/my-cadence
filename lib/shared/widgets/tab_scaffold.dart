import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/shell_scope.dart';
import '../../app/theme/app_theme.dart';
import '../../features/sync/presentation/account_avatar.dart';
import 'section_header.dart';

/// Topo das telas principais: título grande à esquerda. Na aba, a conta e o
/// menu lateral ficam à direita; aberta por cima do shell, há o botão de
/// voltar.
class TabAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TabAppBar({
    required this.title,
    this.subtitle,
    this.onTitleTap,
    this.leading,
    this.titleWidget,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String? subtitle;

  /// Tocar no título (a Agenda abre o calendário) mostra uma seta ao lado.
  final VoidCallback? onTitleTap;

  /// No lugar do título (campo de busca): esconde a conta e o menu.
  final Widget? leading;
  final Widget? titleWidget;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    final scope = ShellScope.maybeOf(context);
    final isTab = scope != null;
    final openMenu = scope?.openMenu;
    final space = context.space;
    return IconButtonTheme(
      // Botões mais juntos: o título é grande e divide a linha com eles.
      data: const IconButtonThemeData(
        style: ButtonStyle(visualDensity: VisualDensity(horizontal: -1)),
      ),
      child: AppBar(
        toolbarHeight: 72,
        automaticallyImplyLeading: !isTab,
        leading: leading,
        titleSpacing: leading == null && (isTab || !Navigator.canPop(context))
            ? space.xl
            : 0,
        actionsPadding: EdgeInsets.only(right: space.sm),
        title: titleWidget ?? _title(context),
        actions: [
          ...actions,
          if (openMenu != null && titleWidget == null) ...[
            const AccountAvatar(),
            IconButton(
              tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
              icon: const Icon(AppIcons.menu),
              onPressed: openMenu,
            ),
          ],
        ],
      ),
    );
  }

  Widget _title(BuildContext context) {
    final text = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Text(title, style: context.text.displaySmall),
          if (onTitleTap != null) ...[
            SizedBox(width: context.space.xs),
            const Icon(AppIcons.dropdown, size: AppIconSize.standard),
          ],
        ],
      ),
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        text,
        if (subtitle != null)
          Text(
            subtitle!,
            style: context.text.bodyMedium!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
      ],
    );
    return onTitleTap == null
        ? content
        : InkWell(
            onTap: onTitleTap,
            borderRadius: context.radius.smAll,
            child: content,
          );
  }
}

/// Scaffold padrão das telas principais, com [TabAppBar], busca e menu.
class TabScaffold extends StatelessWidget {
  const TabScaffold({
    required this.title,
    required this.body,
    this.subtitle,
    this.floatingActionButton,
    this.actions,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget body;

  /// Só fora das abas: na aba, criar fica no meio da barra.
  final Widget? floatingActionButton;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final isTab = ShellScope.isTab(context);
    return Scaffold(
      appBar: TabAppBar(
        title: title,
        subtitle: subtitle,
        actions: [
          ...?actions,
          if (isTab)
            IconButton(
              tooltip: context.l10n.searchAllTooltip,
              icon: const Icon(AppIcons.search),
              onPressed: () => context.push(Routes.search),
            ),
        ],
      ),
      body: body,
      floatingActionButton: isTab ? null : floatingActionButton,
    );
  }
}

/// Tela simples aberta por cima das abas: título grande e uma lista com a
/// margem padrão. As seções usam [ListPageTitle].
class ListPage extends StatelessWidget {
  const ListPage({
    required this.title,
    required this.children,
    this.actions = const [],
    super.key,
  });

  final String title;
  final List<Widget> actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: TabAppBar(title: title, actions: actions),
    body: ListView(
      padding: EdgeInsets.fromLTRB(
        context.space.page,
        context.space.sm,
        context.space.page,
        context.space.xxl + MediaQuery.paddingOf(context).bottom,
      ),
      children: children,
    ),
  );
}

/// Título de seção dentro de uma [ListPage] (a margem já vem da lista).
class ListPageTitle extends StatelessWidget {
  const ListPageTitle(this.title, {this.detail, this.action, super.key});

  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) => SectionHeader(
    title,
    detail: detail,
    action: action,
    padding: EdgeInsets.only(top: context.space.xxl, bottom: context.space.xs),
  );
}
