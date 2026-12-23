import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../core/recurrence.dart';
import '../../core/routine.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import '../../data/providers.dart';
import '../../shared/widgets/appearance_badge.dart';
import '../../shared/widgets/appearance_picker.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/occurrence_strip.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/tab_scaffold.dart';
import 'alarms.dart';
import 'hub/hub_focus.dart';
import 'reminder_offsets.dart';
import 'routine_history_logic.dart';
import 'task_providers.dart';
import 'task_sheet.dart';
import 'templates.dart';
import 'widgets/reschedule_sheet.dart';
import 'widgets/task_tile.dart';

/// Detalhes da tarefa: o que é, quando é, subtarefas, histórico da rotina e
/// foco. As ações ficam numa barra fixa embaixo.
class TaskPage extends ConsumerWidget {
  const TaskPage({required this.taskId, super.key});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final task = ref.watch(taskProvider(taskId));
    return task.when(
      loading: () => Scaffold(appBar: AppBar(), body: const SkeletonPage()),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(icon: AppIcons.error, message: l10n.taskLoadOneError),
      ),
      data: (task) => task == null
          ? Scaffold(
              appBar: AppBar(),
              body: EmptyState(
                icon: AppIcons.searchEmpty,
                message: l10n.taskNotFound,
              ),
            )
          : _TaskHub(task: task),
    );
  }
}

class _TaskHub extends ConsumerWidget {
  const _TaskHub({required this.task});

  final Task task;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    await deleteWithUndo(messenger, ref, task);
  }

  Future<void> _pickAppearance(BuildContext context, WidgetRef ref) async {
    final resolver = ref.read(appearanceResolverProvider);
    // O que vale sem escolha própria: herança sem a cor/ícone da tarefa.
    final inherited = task.copyWith(
      colorKey: const Value(null),
      iconKey: const Value(null),
    );
    final choice = await showAppearancePicker(
      context,
      colorKey: task.colorKey,
      iconKey: task.iconKey,
      inheritedColor: resolver.colorKeyOf(inherited),
      inheritedIcon: AppIcons.of(
        resolver.iconKeyOf(inherited),
        fallback: AppIcons.taskDefault(repeats: task.recurrenceRule != null),
      ),
    );
    if (choice == null) return;
    await ref
        .read(tasksRepositoryProvider)
        .saveTask(
          task.copyWith(
            colorKey: Value(choice.colorKey),
            iconKey: Value(choice.iconKey),
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lang = context.lang;
    final space = context.space;
    final resolver = ref.watch(appearanceResolverProvider);
    final today = ref.watch(todayProvider);
    final tags = ref.watch(taskTagsProvider(task.id)).value ?? const [];
    final parent = task.parentId == null
        ? null
        : ref.watch(taskProvider(task.parentId!)).value;
    final done = task.status == TaskStatus.feita;
    final repo = ref.read(tasksRepositoryProvider);

    final offsets = effectiveReminderOffsets(task);
    final allDayHour =
        ref.watch(allDayReminderHourProvider).value ?? allDayReminderHour;
    final nag = normalizeNagInterval(task.nagIntervalMinutes);
    final canSnooze =
        !done &&
        task.hasTime &&
        task.reminderMode == ReminderMode.alarme &&
        offsets.isNotEmpty;

    Future<void> snoozeTo(DateTime target) async {
      final now = ref.read(clockProvider)();
      await snoozeTaskAlarm(
        task: task,
        targetTime: target,
        now: now,
        scheduler: ref.read(alarmSchedulerProvider),
        lang: lang,
      );
      if (!context.mounted) return;
      final label = formatRelative(target, now, withTime: true, lang: lang);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.snoozedUntil(label))));
    }

    String formatOffset(int m) => reminderOffsetLabel(
      m,
      l10n,
      allDay: !task.hasTime,
      allDayHour: allDayHour,
    );

    final schedule = formatTaskSchedule(
      startAt: task.startAt,
      dueAt: task.dueAt,
      hasTime: task.hasTime,
      today: today,
      lang: lang,
    );
    final alarm = task.reminderMode == ReminderMode.alarme;
    void edit(TaskField field) =>
        context.push(Routes.editTask(task.id, field: field.name));

    return Scaffold(
      appBar: AppBar(
        actionsPadding: EdgeInsets.only(right: space.sm),
        actions: [
          IconButton(
            tooltip: l10n.actionEdit,
            icon: const Icon(AppIcons.edit),
            onPressed: () => context.push(Routes.editTask(task.id)),
          ),
          PopupMenuButton<VoidCallback>(
            icon: const Icon(AppIcons.more),
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: () => saveTaskAsTemplate(context, ref, task),
                child: Text(l10n.templateSave),
              ),
              PopupMenuItem(
                value: () => _delete(context, ref),
                child: Text(l10n.actionDelete),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: _ActionBar(
        task: task,
        onSnooze: canSnooze ? snoozeTo : null,
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: space.xl),
        children: [
          _Inset([
            if (parent != null)
              LinkRow(
                icon: AppIcons.subtask,
                label: l10n.subtaskOf(parent.title),
                onTap: () => context.push(Routes.task(parent.id)),
              ),
            SizedBox(height: space.sm),
            Row(
              children: [
                Tooltip(
                  message: l10n.fieldIconAndColor,
                  child: InkWell(
                    borderRadius: context.radius.lgAll,
                    onTap: () => _pickAppearance(context, ref),
                    child: AppearanceBadge(
                      colorKey: resolver.colorKeyOf(task),
                      icon: AppIcons.of(
                        resolver.iconKeyOf(task),
                        fallback: AppIcons.taskDefault(
                          repeats: task.recurrenceRule != null,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: space.md),
                Expanded(
                  child: Text(
                    task.title,
                    style: context.text.headlineMedium!.copyWith(
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ],
            ),
            if (task.notes case final notes? when notes.trim().isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: space.md),
                child: Text(
                  notes,
                  style: context.text.bodyLarge!.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
            SizedBox(height: space.lg),
            Wrap(
              spacing: space.lg,
              runSpacing: space.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StatusPill(task: task),
                for (final tag in tags)
                  _Meta(
                    leading: Container(
                      width: space.sm,
                      height: space.sm,
                      decoration: BoxDecoration(
                        color: context.palette.byName(tag.colorKey).strong,
                        shape: BoxShape.circle,
                      ),
                    ),
                    label: tag.name,
                    onTap: () => edit(TaskField.tags),
                  ),
                if (task.priority > 0)
                  _Meta(
                    leading: Icon(
                      AppIcons.priority,
                      size: AppIconSize.meta,
                      color: switch (task.priority) {
                        3 => context.palette.danger.strong,
                        2 => context.palette.warning.strong,
                        _ => context.colors.onSurfaceVariant,
                      },
                    ),
                    label: l10n.taskPriorityMeta(
                      priorityLabel(task.priority, l10n).toLowerCase(),
                    ),
                    onTap: () => edit(TaskField.priority),
                  ),
              ],
            ),
            if (task.status == TaskStatus.pausada) ...[
              SizedBox(height: space.lg),
              _PausedBanner(
                onResume: () => repo.setStatus(task.id, TaskStatus.aFazer),
              ),
            ],
            SizedBox(height: space.sm),
            LinkRow(
              icon: AppIcons.date,
              label: schedule ?? l10n.fieldNoDate,
              onTap: done
                  ? null
                  : () => showRescheduleSheet(context, ref, task),
              trailing: done
                  ? null
                  : Text(
                      l10n.rescheduleAction,
                      style: context.text.labelLarge!.copyWith(
                        color: context.colors.primary,
                      ),
                    ),
            ),
            if (task.recurrenceRule case final rule?)
              LinkRow(
                icon: AppIcons.repeat,
                label: RecurrenceRule.parse(rule).describe(lang: lang),
                onTap: () => edit(TaskField.repeat),
              ),
            if (offsets.isNotEmpty)
              LinkRow(
                icon: alarm ? AppIcons.alarm : AppIcons.notification,
                label:
                    '${offsets.map(formatOffset).join(', ')}'
                    '${alarm ? ' · ${l10n.reminderModeAlarm}' : ''}',
                detail: nag == null
                    ? null
                    : l10n.nagHubDetail(nag, maxNagRepeats),
                onTap: () => edit(TaskField.remind),
              ),
          ]),
          // De ponta a ponta, como nas listas: a margem é do próprio item.
          _Subtasks(task: task, today: today),
          _Inset([
            if (task.recurrenceRule case final rule?)
              _RoutineHistory(
                taskId: task.id,
                rule: RecurrenceRule.parse(rule),
                today: today,
              ),
            HubFocus(task: task),
          ]),
        ],
      ),
    );
  }
}

/// Trecho da tela com a margem lateral padrão.
class _Inset extends StatelessWidget {
  const _Inset(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: context.space.page),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Situação da tarefa; tocar troca.
class _StatusPill extends ConsumerWidget {
  const _StatusPill({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    return PopupMenuButton<TaskStatus>(
      tooltip: l10n.taskChangeStatus,
      initialValue: task.status,
      borderRadius: context.radius.pillAll,
      onSelected: (s) => s == TaskStatus.feita
          ? completeAndAnnounce(ScaffoldMessenger.of(context), ref, task)
          : ref.read(tasksRepositoryProvider).setStatus(task.id, s),
      itemBuilder: (_) => [
        for (final s in TaskStatus.values)
          PopupMenuItem(value: s, child: Text(s.labelFor(l10n))),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: EdgeInsets.only(left: space.md, right: space.sm),
        decoration: BoxDecoration(
          color: context.colors.surfaceContainerHigh,
          borderRadius: context.radius.pillAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(task.status.labelFor(l10n), style: context.text.labelLarge),
            SizedBox(width: space.xs),
            const Icon(AppIcons.dropdown, size: AppIconSize.meta),
          ],
        ),
      ),
    );
  }
}

/// Tag ou prioridade, em texto; tocar edita.
class _Meta extends StatelessWidget {
  const _Meta({
    required this.leading,
    required this.label,
    required this.onTap,
  });

  final Widget leading;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: context.radius.smAll,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 36),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          SizedBox(width: context.space.sm),
          Flexible(
            child: Text(
              label,
              style: context.text.bodyMedium!.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PausedBanner extends StatelessWidget {
  const _PausedBanner({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    final tones = context.palette.warning;
    return Container(
      padding: EdgeInsets.all(space.md),
      decoration: BoxDecoration(
        color: tones.tint,
        borderRadius: context.radius.lgAll,
      ),
      child: Row(
        children: [
          Icon(AppIcons.pause, size: AppIconSize.standard, color: tones.onTint),
          SizedBox(width: space.sm),
          Expanded(
            child: Text(
              context.l10n.pausedBanner,
              style: context.text.bodySmall!.copyWith(color: tones.onTint),
            ),
          ),
          TextButton(
            onPressed: onResume,
            child: Text(context.l10n.actionResume),
          ),
        ],
      ),
    );
  }
}

/// O que se faz com a tarefa, sempre à mão: adiar, focar e concluir.
class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.task, required this.onSnooze});

  final Task task;
  final Future<void> Function(DateTime target)? onSnooze;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final done = task.status == TaskStatus.feita;
    void toggle() => toggleDone(ScaffoldMessenger.of(context), ref, task);
    const size = Size(64, 52);
    final shape = RoundedRectangleBorder(borderRadius: context.radius.lgAll);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          space.page,
          space.sm,
          space.page,
          space.md,
        ),
        child: Row(
          children: [
            if (onSnooze case final snooze?) ...[
              _SnoozeButton(onSelect: snooze),
              SizedBox(width: space.sm),
            ],
            _SquareAction(
              tooltip: l10n.statsStartFocus,
              icon: AppIcons.pomodoro,
              onTap: () => context.push(Routes.pomodoro(taskId: task.id)),
            ),
            SizedBox(width: space.sm),
            Expanded(
              child: done
                  ? FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: size,
                        shape: shape,
                      ),
                      icon: const Icon(AppIcons.undo),
                      label: Text(l10n.actionReopen),
                      onPressed: toggle,
                    )
                  : FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: size,
                        shape: shape,
                      ),
                      icon: const Icon(AppIcons.check),
                      label: Text(l10n.actionComplete),
                      onPressed: toggle,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botão quadrado da barra de ações. Sem [onTap], quem recebe o toque é quem
/// o envolve (o menu de adiar).
class _SquareAction extends StatelessWidget {
  const _SquareAction({required this.icon, this.tooltip, this.onTap});

  final IconData icon;
  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      child: Icon(icon, color: context.colors.onSurface),
    );
    final button = Material(
      color: context.colors.surfaceContainerHigh,
      borderRadius: context.radius.lgAll,
      child: onTap == null
          ? box
          : InkWell(
              onTap: onTap,
              borderRadius: context.radius.lgAll,
              child: box,
            ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

class _SnoozeButton extends ConsumerWidget {
  const _SnoozeButton({required this.onSelect});

  final Future<void> Function(DateTime target) onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final allDayHour =
        ref.watch(allDayReminderHourProvider).value ?? allDayReminderHour;
    final now = ref.read(clockProvider)();
    final tomorrow = tomorrowMorningAt(now, allDayHour: allDayHour);
    return PopupMenuButton<String>(
      tooltip: l10n.actionSnooze,
      onSelected: (choice) {
        final current = ref.read(clockProvider)();
        switch (choice) {
          case '10m':
            onSelect(current.add(snoozeDuration));
          case '1h':
            onSelect(current.add(snoozeLongDuration));
          case 'tomorrow':
            onSelect(tomorrowMorningAt(current, allDayHour: allDayHour));
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: '10m', child: Text(l10n.snooze10Min)),
        PopupMenuItem(value: '1h', child: Text(l10n.snooze1Hour)),
        PopupMenuItem(
          value: 'tomorrow',
          child: Text(l10n.snoozeTomorrowMorning(formatTime(tomorrow))),
        ),
      ],
      child: const _SquareAction(icon: AppIcons.snooze),
    );
  }
}

class _Subtasks extends ConsumerStatefulWidget {
  const _Subtasks({required this.task, required this.today});

  final Task task;
  final DateTime today;

  @override
  ConsumerState<_Subtasks> createState() => _SubtasksState();
}

class _SubtasksState extends ConsumerState<_Subtasks> {
  final _input = TextEditingController();
  final _focus = FocusNode();

  /// Ordem local logo após arrastar, até o banco devolver a nova ordem.
  List<Task>? _reordered;

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final title = _input.text.trim();
    if (title.isEmpty) return;
    _input.clear();
    _focus.requestFocus(); // continua digitando a próxima
    await ref
        .read(tasksRepositoryProvider)
        .createTask(title: title, parentId: widget.task.id);
  }

  Future<void> _reorder(List<Task> current, int from, int to) async {
    final list = [...current];
    final moved = list.removeAt(from);
    list.insert(to, moved); // `onReorderItem` já ajusta o índice
    setState(() => _reordered = list);
    await ref.read(tasksRepositoryProvider).reorder([
      for (final t in list) t.id,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final fromDb =
        ref.watch(subtasksProvider(widget.task.id)).value ?? const [];
    // Descarta a ordem local assim que o banco confirma a mesma ordem.
    if (_reordered != null &&
        _reordered!.map((t) => t.id).join() == fromDb.map((t) => t.id).join()) {
      _reordered = null;
    }
    final subtasks = _reordered ?? fromDb;
    final doneCount = subtasks
        .where((t) => t.status == TaskStatus.feita)
        .length;

    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Inset([
          ListPageTitle(
            l10n.subtasksSection,
            detail: subtasks.isEmpty ? null : '$doneCount/${subtasks.length}',
          ),
        ]),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) => _reorder(subtasks, from, to),
          children: [
            for (final (index, sub) in subtasks.indexed)
              SwipeableTaskTile(
                key: ValueKey(sub.id),
                tile: TaskTile(
                  task: sub,
                  today: widget.today,
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        context.space.sm,
                        context.space.sm,
                        // Alinha os pontos à margem da página.
                        context.space.sm + 6,
                        context.space.sm,
                      ),
                      child: Icon(
                        AppIcons.dragHandle,
                        semanticLabel: l10n.actionDrag,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.space.page,
            context.space.xs,
            context.space.page,
            0,
          ),
          child: TextField(
            controller: _input,
            focusNode: _focus,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: l10n.subtasksAddHint,
              prefixIcon: const Icon(AppIcons.add),
              suffixIcon: IconButton(
                tooltip: l10n.actionAdd,
                icon: const Icon(AppIcons.send),
                onPressed: _add,
              ),
            ),
            onSubmitted: (_) => _add(),
          ),
        ),
      ],
    );
  }
}

/// Sequência e últimos dias da rotina; tocar abre o histórico completo.
class _RoutineHistory extends ConsumerWidget {
  const _RoutineHistory({
    required this.taskId,
    required this.rule,
    required this.today,
  });

  final String taskId;
  final RecurrenceRule rule;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final colors = context.colors;
    final completions = <TaskCompletion>[
      ...ref.watch(completionsProvider(taskId)).value ?? const [],
    ]..sort((a, b) => a.occurrence.compareTo(b.occurrence));
    final summary = summarizeRoutineHistory(completions);
    final streak = routineStreak(rule, [
      for (final c in completions)
        if (c.status == OccurrenceStatus.concluida) c.occurrence,
    ], today);
    final daily = rule.frequency == Frequency.daily && rule.interval == 1;
    final unit = switch ((daily, streak == 1)) {
      (true, true) => l10n.routineDaySingular,
      (true, false) => l10n.routineDayPlural,
      (false, true) => l10n.routineTimeSingular,
      (false, false) => l10n.routineTimePlural,
    };
    final total = summary.total == 0
        ? l10n.routineNotCompletedYet
        : l10n.hubRoutineDone(summary.done, summary.total);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListPageTitle(l10n.routineHistory),
        SizedBox(height: space.xs),
        Material(
          color: colors.surfaceContainerLow,
          borderRadius: context.radius.lgAll,
          child: InkWell(
            borderRadius: context.radius.lgAll,
            onTap: () => context.push(Routes.taskHistory(taskId)),
            child: Padding(
              padding: EdgeInsets.all(space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (streak > 0) ...[
                        Icon(
                          AppIcons.streak,
                          size: AppIconSize.standard,
                          color: colors.primary,
                        ),
                        SizedBox(width: space.sm),
                      ],
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: streak > 0
                                ? l10n.routineStreakDays(streak, unit)
                                : total,
                            children: [
                              if (streak > 0)
                                TextSpan(
                                  text: '  $total',
                                  style: context.text.bodyMedium!.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                          style: context.text.titleMedium,
                        ),
                      ),
                      Icon(
                        AppIcons.chevronRight,
                        size: AppIconSize.standard,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                  if (completions.isNotEmpty) ...[
                    SizedBox(height: space.lg),
                    OccurrenceStrip(
                      days: [
                        for (final c in completions)
                          (
                            day: c.occurrence,
                            done: c.status == OccurrenceStatus.concluida,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
