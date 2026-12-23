import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/l10n/l10n.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/dates.dart';
import '../../../core/recurrence.dart';
import '../../../data/db/database.dart';
import '../../../data/db/enums.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/form_controls.dart';
import '../../../shared/widgets/pressable.dart';
import '../hub/hub_stats.dart' show formatDuration;
import '../task_lists.dart';
import '../task_providers.dart';

/// Conclui ou reabre a tarefa. Rotina concluída avança para a próxima
/// ocorrência e o SnackBar avisa quando ela é.
Future<void> toggleDone(
  ScaffoldMessengerState messenger,
  WidgetRef ref,
  Task task,
) async {
  final repo = ref.read(tasksRepositoryProvider);
  if (task.status == TaskStatus.feita) {
    await repo.setStatus(task.id, TaskStatus.aFazer);
    return;
  }
  await completeAndAnnounce(messenger, ref, task);
}

/// Conclui (via [TasksRepository.completeTask]) e, se for rotina, mostra a
/// próxima ocorrência.
Future<void> completeAndAnnounce(
  ScaffoldMessengerState messenger,
  WidgetRef ref,
  Task task,
) async {
  final today = ref.read(todayProvider);
  final updated = await ref.read(tasksRepositoryProvider).completeTask(task.id);
  if (task.recurrenceRule == null || updated == null) return;
  final l10n = messenger.context.l10n;
  final lang = messenger.context.lang;
  final next = updated.dueAt;
  final message = updated.status == TaskStatus.feita || next == null
      ? l10n.routineEnded
      : l10n.routineNext(
          formatRelative(next, today, withTime: updated.hasTime, lang: lang),
        );
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Exclui a tarefa (e subtarefas) e oferece "Desfazer" no SnackBar.
Future<void> deleteWithUndo(
  ScaffoldMessengerState messenger,
  WidgetRef ref,
  Task task,
) async {
  final l10n = messenger.context.l10n;
  // Lidos antes de qualquer await: quem chamou pode sair da árvore.
  final repo = ref.read(tasksRepositoryProvider);
  final ids = await repo.deleteTask(task.id);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          ids.length > 1
              ? l10n.taskDeletedWithSubtasks(task.title, ids.length - 1)
              : l10n.taskDeleted(task.title),
        ),
        action: SnackBarAction(
          label: l10n.actionUndo,
          onPressed: () => repo.restoreTasks(ids),
        ),
      ),
    );
}

/// Item de tarefa: marcador, título e uma linha de detalhes (tags, repetição,
/// subtarefas). A data fica à direita ou, em Hoje, a hora numa coluna à
/// esquerda.
class TaskTile extends ConsumerStatefulWidget {
  const TaskTile({
    required this.task,
    required this.today,
    this.depth = 0,
    this.trailing,
    this.showTimeColumn = false,
    super.key,
  });

  final Task task;
  final DateTime today;

  /// Nível na árvore (recuo à esquerda).
  final int depth;
  final Widget? trailing;

  /// Mostra a hora (ou o dia, se atrasada) numa coluna à esquerda.
  final bool showTimeColumn;

  @override
  ConsumerState<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends ConsumerState<TaskTile> {
  /// Estado mostrado durante a animação, antes de gravar no banco.
  bool? _pendingDone;

  bool get _done => _pendingDone ?? widget.task.status == TaskStatus.feita;

  Future<void> _toggle() async {
    final completing = !_done;
    setState(() => _pendingDone = completing);
    if (completing) unawaited(HapticFeedback.lightImpact());
    await Future<void>.delayed(context.motion.base);
    if (!mounted) return;
    await toggleDone(ScaffoldMessenger.of(context), ref, widget.task);
    if (mounted) setState(() => _pendingDone = null);
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final l10n = context.l10n;
    final lang = context.lang;
    final colors = context.colors;
    final space = context.space;
    final metrics = ref.watch(taskMetricsProvider)[task.id];
    final tags = ref.watch(tagNamesByTaskProvider)[task.id] ?? const [];
    final rule = task.recurrenceRule == null
        ? null
        : RecurrenceRule.tryParse(task.recurrenceRule!);

    final moment = taskMoment(task);
    final overdue =
        !_done && task.dueAt != null && task.dueAt!.isBefore(widget.today);
    final sameDay = moment != null && isSameDay(moment, widget.today);
    final time = task.hasTime && moment != null ? formatTime(moment) : null;
    final day = moment == null
        ? null
        : formatShortDay(moment, widget.today, lang: lang);
    final when = widget.showTimeColumn
        ? (sameDay ? time : day)
        : sameDay || overdue
        ? (sameDay ? time ?? day : day)
        : [?day, ?time].join(', ');
    final whenStyle = context.text.bodyMedium!.tabular.copyWith(
      color: overdue ? context.palette.late.strong : colors.onSurfaceVariant,
      fontWeight: overdue && !widget.showTimeColumn ? FontWeight.w600 : null,
    );

    final details = [
      if (task.hasTime &&
          task.startAt != null &&
          task.dueAt != null &&
          task.dueAt!.isAfter(task.startAt!) &&
          isSameDay(task.startAt!, task.dueAt!))
        l10n.taskUntil(formatTime(task.dueAt!)),
      if (task.status == TaskStatus.fazendo ||
          task.status == TaskStatus.pausada)
        task.status.labelFor(l10n),
      ...tags,
      if (rule != null) lowerFirst(rule.describe(lang: lang)),
      if (metrics != null && metrics.subtasks > 0)
        l10n.taskSubtasksOf(metrics.subtasksDone, metrics.subtasks),
      if (metrics != null && metrics.focus.inMinutes > 0)
        l10n.taskFocused(formatDuration(metrics.focus))
      else if (task.estimatedMinutes case final minutes?)
        l10n.taskExpected(formatDuration(Duration(minutes: minutes))),
      if (task.priority >= 2)
        l10n.taskPriorityMeta(lowerFirst(priorityLabel(task.priority, l10n))),
    ].join(', ');
    final detailLine = upperFirst(details);

    return Pressable(
      child: InkWell(
        onTap: () => context.push(Routes.task(task.id)),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            // O marcador tem 44 de toque e 24 visíveis: 10 de folga.
            (widget.showTimeColumn ? space.xl : space.xl - 10) +
                24.0 * widget.depth,
            space.xs,
            widget.trailing == null ? space.xl : space.sm,
            space.xs,
          ),
          child: Row(
            children: [
              if (widget.showTimeColumn)
                SizedBox(
                  width: 46,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(when ?? '', style: whenStyle),
                  ),
                ),
              _Check(done: _done, onTap: _toggle),
              SizedBox(width: space.xs),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 50),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: context.motion.base,
                        style: context.text.titleMedium!.copyWith(
                          color: _done
                              ? colors.onSurfaceVariant
                              : colors.onSurface,
                          decoration: _done ? TextDecoration.lineThrough : null,
                          decorationColor: colors.onSurfaceVariant,
                        ),
                        child: Text(
                          task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (details.isNotEmpty)
                        Text(
                          detailLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodyMedium!.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (!widget.showTimeColumn && when != null) ...[
                SizedBox(width: space.md),
                Text(when, style: whenStyle),
              ],
              ?widget.trailing,
            ],
          ),
        ),
      ),
    );
  }
}

String upperFirst(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "Todo dia" → "todo dia", para seguir uma vírgula.
String lowerFirst(String s) =>
    s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

/// Marcador de concluir, com área de toque de 44 dp.
class _Check extends StatelessWidget {
  const _Check({required this.done, required this.onTap});

  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: done,
    button: true,
    label: done ? context.l10n.actionReopen : context.l10n.actionComplete,
    child: InkResponse(
      onTap: onTap,
      radius: 22,
      child: SizedBox.square(
        dimension: 44,
        child: Center(child: CheckMark(selected: done)),
      ),
    ),
  );
}

/// [TaskTile] com deslizar: para a direita conclui/reabre, para a esquerda
/// exclui (com desfazer).
class SwipeableTaskTile extends ConsumerStatefulWidget {
  const SwipeableTaskTile({required this.tile, super.key});

  final TaskTile tile;

  @override
  ConsumerState<SwipeableTaskTile> createState() => _SwipeableTaskTileState();
}

class _SwipeableTaskTileState extends ConsumerState<SwipeableTaskTile> {
  // Depois de deslizar para excluir, some da árvore na hora (a lista do banco
  // chega um instante depois).
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    final l10n = context.l10n;
    final task = widget.tile.task;
    final colors = Theme.of(context).colorScheme;
    final done = task.status == TaskStatus.feita;
    return Dismissible(
      key: ValueKey('dismiss-${task.id}'),
      background: _SwipeBackground(
        color: colors.primaryContainer,
        foreground: colors.onPrimaryContainer,
        icon: done ? AppIcons.undo : AppIcons.check,
        label: done ? l10n.actionReopen : l10n.actionComplete,
        alignment: AlignmentDirectional.centerStart,
      ),
      secondaryBackground: _SwipeBackground(
        color: colors.errorContainer,
        foreground: colors.onErrorContainer,
        icon: AppIcons.delete,
        label: l10n.actionDelete,
        alignment: AlignmentDirectional.centerEnd,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await toggleDone(ScaffoldMessenger.of(context), ref, task);
          return false; // a linha continua, só muda o estado
        }
        return true;
      },
      onDismissed: (_) {
        setState(() => _dismissed = true);
        deleteWithUndo(ScaffoldMessenger.of(context), ref, task);
      },
      child: widget.tile,
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.foreground,
    required this.icon,
    required this.label,
    required this.alignment,
  });

  final Color color;
  final Color foreground;
  final IconData icon;
  final String label;
  final AlignmentDirectional alignment;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: context.space.xl),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: foreground),
              SizedBox(width: context.space.sm),
              Text(
                label,
                style: context.text.labelLarge!.copyWith(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
