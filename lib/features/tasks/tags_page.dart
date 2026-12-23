import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/nav_tabs.dart';
import '../../app/nav_tabs_providers.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../shared/widgets/appearance_badge.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/tab_scaffold.dart';
import 'tags_logic.dart';
import 'task_lists.dart';
import 'task_providers.dart';
import 'widgets/tag_sheet.dart';

/// Tela de gerenciamento de tags: criar, renomear, trocar cor e excluir
/// (mostrando quantas tarefas usam cada tag).
class TagsPage extends ConsumerWidget {
  const TagsPage({super.key});

  Future<void> _createTag(
    BuildContext context,
    WidgetRef ref,
    List<Tag> existing,
  ) async {
    final repo = ref.read(tasksRepositoryProvider);
    final created = await showTagSheet(
      context,
      existingNames: [for (final t in existing) t.name],
    );
    if (created == null) return;
    await repo.createTag(name: created.name, colorKey: created.colorKey);
  }

  Future<void> _editTag(
    BuildContext context,
    WidgetRef ref,
    Tag tag,
    List<Tag> existing,
  ) async {
    final repo = ref.read(tasksRepositoryProvider);
    final updated = await showTagSheet(
      context,
      initialName: tag.name,
      initialColorKey: tag.colorKey,
      existingNames: [
        for (final t in existing)
          if (t.id != tag.id) t.name,
      ],
    );
    if (updated == null) return;
    await repo.saveTag(
      tag.copyWith(name: updated.name, colorKey: updated.colorKey),
    );
  }

  Future<void> _deleteTag(
    BuildContext context,
    WidgetRef ref,
    Tag tag,
    int taskCount,
  ) async {
    // Lidos antes do diálogo (regra do projeto: ref pode sumir após await).
    final repo = ref.read(tasksRepositoryProvider);
    final filterNotifier = ref.read(taskFilterProvider.notifier);
    final currentFilter = ref.read(taskFilterProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.tagDeleteTitle(tag.name)),
        content: Text(
          taskCount == 0
              ? l10n.tagDeleteUnusedMessage
              : l10n.tagDeleteUsedMessage(taskCount),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await repo.deleteTag(tag.id);
    if (currentFilter.tagIds.contains(tag.id)) {
      filterNotifier.update(
        (f) => f.copyWith(tagIds: {...f.tagIds}..remove(tag.id)),
      );
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.tagDeleted(tag.name))));
  }

  void _viewTasks(BuildContext context, WidgetRef ref, Tag tag) {
    final sort = ref.read(taskFilterProvider).sort;
    ref
        .read(taskFilterProvider.notifier)
        .update((_) => TaskFilter(tagIds: {tag.id}, sort: sort));
    final barTabs = ref.read(navTabsProvider);
    if (barTabs.contains(NavTab.tasks)) {
      context.go(NavTab.tasks.tabRoute);
    } else {
      context.pushReplacement(NavTab.tasks.overlayRoute);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tagsAsync = ref.watch(tagsProvider);
    final tasks = ref.watch(allTasksProvider).value ?? const <Task>[];
    final links = ref.watch(tagIdsByTaskProvider).value ?? const {};
    final counts = countTasksPerTag(
      liveTaskIds: [for (final t in tasks) t.id],
      tagIdsByTask: links,
    );
    final currentTags = tagsAsync.value ?? const <Tag>[];

    return Scaffold(
      appBar: TabAppBar(
        title: l10n.navTags,
        actions: [
          IconButton(
            tooltip: l10n.tagNew,
            icon: const Icon(AppIcons.add),
            onPressed: () => _createTag(context, ref, currentTags),
          ),
        ],
      ),
      body: tagsAsync.when(
        loading: () => const SkeletonList(),
        error: (_, _) =>
            EmptyState(icon: AppIcons.error, message: l10n.tagsLoadError),
        data: (tags) => tags.isEmpty
            ? EmptyState(
                icon: AppIcons.tag,
                message: l10n.tagsEmpty,
                action: FilledButton.tonal(
                  onPressed: () => _createTag(context, ref, tags),
                  child: Text(l10n.tagNew),
                ),
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(
                  context.space.page,
                  context.space.sm,
                  context.space.page,
                  context.space.xxl + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  for (final tag in tags)
                    _TagRow(
                      tag: tag,
                      taskCount: counts[tag.id] ?? 0,
                      onViewTasks: () => _viewTasks(context, ref, tag),
                      onEdit: () => _editTag(context, ref, tag, tags),
                      onDelete: () =>
                          _deleteTag(context, ref, tag, counts[tag.id] ?? 0),
                    ),
                ],
              ),
      ),
    );
  }
}

class _TagRow extends StatelessWidget {
  const _TagRow({
    required this.tag,
    required this.taskCount,
    required this.onViewTasks,
    required this.onEdit,
    required this.onDelete,
  });

  final Tag tag;
  final int taskCount;
  final VoidCallback onViewTasks;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LinkRow(
      leading: AppearanceBadge(colorKey: tag.colorKey, icon: AppIcons.tag),
      label: tag.name,
      detail: l10n.tagTaskCount(taskCount),
      onTap: onEdit,
      trailing: PopupMenuButton<VoidCallback>(
        tooltip: l10n.tagOptions,
        icon: const Icon(AppIcons.more),
        onSelected: (action) => action(),
        itemBuilder: (_) => [
          if (taskCount > 0)
            PopupMenuItem(value: onViewTasks, child: Text(l10n.tagViewTasks)),
          PopupMenuItem(value: onEdit, child: Text(l10n.tagEdit)),
          PopupMenuItem(value: onDelete, child: Text(l10n.actionDelete)),
        ],
      ),
    );
  }
}
