import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/shell.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../shared/widgets/app_drawer.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/tab_scaffold.dart';
import '../../shared/widgets/tag_chip.dart';
import 'task_lists.dart';
import 'task_providers.dart';
import 'widgets/task_tile.dart';

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key});

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  final _search = TextEditingController();
  bool _searching = false;

  /// Tarefas com subtarefas abertas.
  final Set<String> _expanded = {};

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(taskFilterProvider).query;
    _searching = _search.text.isNotEmpty;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(String query) => ref
      .read(taskFilterProvider.notifier)
      .update((f) => f.copyWith(query: query));

  void _closeSearch() {
    _search.clear();
    _setQuery('');
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final filter = ref.watch(taskFilterProvider);
    final tree = ref.watch(taskTreeProvider);
    final today = ref.watch(todayProvider);
    // Com busca ou filtro ativo, tudo aberto para mostrar onde estão os achados.
    final expandAll = filter.query.trim().isNotEmpty || filter.activeCount > 0;
    final isTab = AppShell.isTab(context);

    final view = ref.watch(taskViewProvider);
    final done = ref.watch(doneTasksProvider);

    return Scaffold(
      appBar: TabAppBar(
        title: l10n.navTasks,
        leading: _searching
            ? IconButton(
                tooltip: l10n.tasksCloseSearch,
                icon: const Icon(AppIcons.back),
                onPressed: _closeSearch,
              )
            : null,
        titleWidget: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: l10n.tasksSearchHint,
                  border: InputBorder.none,
                ),
                onChanged: _setQuery,
              )
            : null,
        actions: [
          if (!_searching)
            IconButton(
              tooltip: l10n.actionSearch,
              icon: const Icon(AppIcons.search),
              onPressed: () => setState(() => _searching = true),
            ),
          IconButton(
            tooltip: l10n.tasksFilterAndSort,
            icon: Badge(
              isLabelVisible: filter.activeCount > 0,
              label: Text('${filter.activeCount}'),
              child: const Icon(AppIcons.filter),
            ),
            onPressed: () => showModalBottomSheet<void>(
              useRootNavigator: true,
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (_) => const _FilterSheet(),
            ),
          ),
        ],
      ),
      drawer: isTab ? const AppDrawer() : null,
      floatingActionButton: isTab
          ? null
          : FloatingActionButton(
              heroTag: null,
              tooltip: l10n.tasksNew,
              onPressed: () => context.push(Routes.newTask()),
              child: const Icon(AppIcons.add),
            ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.space.xl,
              context.space.xs,
              context.space.xl,
              context.space.sm,
            ),
            child: SegmentRow<TaskView>(
              options: [
                (TaskView.abertas, l10n.tasksOpen),
                (TaskView.rotinas, l10n.statsRoutines),
                (TaskView.feitas, l10n.tasksDone),
              ],
              selected: view,
              onSelected: ref.read(taskViewProvider.notifier).set,
            ),
          ),
          Expanded(
            child: tree.when(
              loading: () => const SkeletonList(),
              error: (_, _) => EmptyState(
                icon: AppIcons.error,
                message: l10n.tasksLoadError,
              ),
              data: (nodes) {
                final rows = switch (view) {
                  TaskView.abertas => _openRows(
                    nodes,
                    today,
                    filter,
                    expandAll,
                  ),
                  TaskView.rotinas => _nodeRows(
                    routineNodes(nodes),
                    today,
                    expandAll,
                  ),
                  TaskView.feitas => _doneRows(done, today),
                };
                if (rows.isEmpty) return _empty(context, view, expandAll);
                return ListView(
                  key: PageStorageKey(view),
                  padding: EdgeInsets.only(
                    bottom:
                        context.space.xxxl +
                        MediaQuery.paddingOf(context).bottom,
                  ),
                  children: rows,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context, TaskView view, bool filtering) {
    final l10n = context.l10n;
    if (filtering) {
      return EmptyState(
        icon: AppIcons.filterOff,
        message: l10n.tasksNoMatches,
        action: TextButton(
          onPressed: () {
            _closeSearch();
            ref.read(taskFilterProvider.notifier).clear();
          },
          child: Text(l10n.tasksClearFilters),
        ),
      );
    }
    return EmptyState(
      icon: view == TaskView.rotinas ? AppIcons.repeat : AppIcons.tasks,
      message: switch (view) {
        TaskView.abertas => l10n.tasksEmptyCreated,
        TaskView.rotinas => l10n.tasksNoRoutines,
        TaskView.feitas => l10n.tasksNoneDone,
      },
      action: view == TaskView.feitas
          ? null
          : FilledButton.tonal(
              onPressed: () => context.push(Routes.newTask()),
              child: Text(l10n.tasksCreate),
            ),
    );
  }

  /// Abertas por prazo; com outra ordenação escolhida, uma lista só.
  List<Widget> _openRows(
    List<TaskNode> nodes,
    DateTime today,
    TaskFilter filter,
    bool expandAll,
  ) {
    if (filter.sort != TaskSort.manual && filter.sort != TaskSort.prazo) {
      return _nodeRows(nodes, today, expandAll);
    }
    final l10n = context.l10n;
    return [
      for (final MapEntry(key: group, value: list) in groupByDue(
        nodes,
        today,
      ).entries) ...[
        SectionHeader(
          switch (group) {
            TaskGroup.atrasadas => l10n.todayOverdue,
            TaskGroup.hoje => l10n.quickDateToday,
            TaskGroup.proximas => l10n.tasksUpcoming,
            TaskGroup.semData => l10n.todayUndated,
            TaskGroup.pausadas => l10n.tasksPausedGroup,
          },
          color: group == TaskGroup.atrasadas
              ? context.palette.late.strong
              : null,
        ),
        ..._nodeRows(list, today, expandAll),
      ],
    ];
  }

  List<Widget> _nodeRows(
    List<TaskNode> level,
    DateTime today,
    bool expandAll, [
    int depth = 0,
  ]) {
    final l10n = context.l10n;
    final rows = <Widget>[];
    for (final node in level) {
      final id = node.task.id;
      final open = expandAll || _expanded.contains(id);
      rows.add(
        SwipeableTaskTile(
          key: ValueKey(id),
          tile: TaskTile(
            task: node.task,
            today: today,
            depth: depth,
            trailing: node.children.isEmpty || expandAll
                ? null
                : IconButton(
                    tooltip: open
                        ? l10n.tasksCollapseSubtasks
                        : l10n.tasksExpandSubtasks,
                    icon: Icon(open ? AppIcons.collapse : AppIcons.expand),
                    onPressed: () => setState(
                      () => open ? _expanded.remove(id) : _expanded.add(id),
                    ),
                  ),
          ),
        ),
      );
      if (open) {
        rows.addAll(_nodeRows(node.children, today, expandAll, depth + 1));
      }
    }
    return rows;
  }

  /// Feitas, com um título a cada dia de conclusão.
  List<Widget> _doneRows(List<Task> tasks, DateTime today) {
    final rows = <Widget>[];
    DateTime? current;
    for (final task in tasks) {
      final day = startOfDay(task.completedAt ?? task.updatedAt);
      if (day != current) {
        current = day;
        rows.add(SectionHeader(formatRelative(day, today, lang: context.lang)));
      }
      rows.add(
        SwipeableTaskTile(
          key: ValueKey(task.id),
          tile: TaskTile(task: task, today: today),
        ),
      );
    }
    return rows;
  }
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final filter = ref.watch(taskFilterProvider);
    final notifier = ref.read(taskFilterProvider.notifier);
    final tags = ref.watch(tagsProvider).value ?? const [];

    Set<T> toggled<T>(Set<T> set, T value) =>
        set.contains(value) ? ({...set}..remove(value)) : {...set, value};

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.tasksFilterAndSort,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: notifier.clear,
                  child: Text(l10n.actionClear),
                ),
              ],
            ),
            _ChipGroup(
              title: l10n.tasksSortBy,
              children: [
                for (final sort in TaskSort.values)
                  ChoiceChip(
                    label: Text(sort.labelFor(l10n)),
                    selected: filter.sort == sort,
                    onSelected: (_) =>
                        notifier.update((f) => f.copyWith(sort: sort)),
                  ),
              ],
            ),
            _ChipGroup(
              title: l10n.fieldPriority,
              children: [
                for (var p = 3; p >= 0; p--)
                  FilterChip(
                    label: Text(priorityLabel(p, l10n)),
                    selected: filter.priorities.contains(p),
                    onSelected: (_) => notifier.update(
                      (f) => f.copyWith(priorities: toggled(f.priorities, p)),
                    ),
                  ),
              ],
            ),
            if (tags.isNotEmpty)
              _ChipGroup(
                title: l10n.fieldTags,
                children: [
                  for (final tag in tags)
                    TagChip(
                      name: tag.name,
                      colorKey: tag.colorKey,
                      selected: filter.tagIds.contains(tag.id),
                      onSelected: (_) => notifier.update(
                        (f) => f.copyWith(tagIds: toggled(f.tagIds, tag.id)),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ChipGroup extends StatelessWidget {
  const _ChipGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: children),
        ],
      ),
    );
  }
}
