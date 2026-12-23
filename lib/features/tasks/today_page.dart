import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/tab_scaffold.dart';
import '../stats/daily_goals_strip.dart';
import 'task_lists.dart';
import 'task_providers.dart';
import 'widgets/task_tile.dart';

/// Hoje: o dia em ordem, por partes (manhã, tarde, noite, dia inteiro).
class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lang = context.lang;
    final space = context.space;
    final today = ref.watch(todayProvider);
    final overdue = ref.watch(overdueTasksProvider);
    final dueToday = ref.watch(todayTasksProvider);
    final undated = ref.watch(undatedTasksProvider);

    void create() => context.push(Routes.newTask(date: today));

    final Widget body;
    if (overdue.hasError || dueToday.hasError || undated.hasError) {
      body = EmptyState(icon: AppIcons.error, message: l10n.tasksLoadError);
    } else if (!overdue.hasValue || !dueToday.hasValue || !undated.hasValue) {
      body = const SkeletonList();
    } else if (overdue.requireValue.isEmpty &&
        dueToday.requireValue.isEmpty &&
        undated.requireValue.isEmpty) {
      body = Column(
        children: [
          const DailyGoalsStrip(),
          Expanded(
            child: EmptyState(
              icon: AppIcons.today,
              message: l10n.todayEmpty,
              action: FilledButton.tonal(
                onPressed: create,
                child: Text(l10n.tasksCreate),
              ),
            ),
          ),
        ],
      );
    } else {
      List<Widget> tiles(List<Task> tasks) => [
        for (final task in tasks)
          SwipeableTaskTile(
            key: ValueKey(task.id),
            tile: TaskTile(task: task, today: today, showTimeColumn: true),
          ),
      ];
      final day = dueToday.requireValue;
      body = ListView(
        padding: EdgeInsets.only(
          bottom: space.xxxl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (day.isNotEmpty)
            _DayProgress(
              done: day.where((t) => t.status == TaskStatus.feita).length,
              total: day.length,
            ),
          const DailyGoalsStrip(),
          if (overdue.requireValue.isNotEmpty) ...[
            SectionHeader(
              l10n.todayOverdue,
              detail: '${overdue.requireValue.length}',
              color: context.palette.late.strong,
            ),
            ...tiles(overdue.requireValue),
          ],
          for (final MapEntry(key: part, value: tasks) in groupByDayPart(
            day,
          ).entries) ...[
            SectionHeader(switch (part) {
              DayPart.manha => l10n.todayMorning,
              DayPart.tarde => l10n.todayAfternoon,
              DayPart.noite => l10n.todayEvening,
              DayPart.diaInteiro => l10n.fieldAllDay,
            }),
            ...tiles(tasks),
          ],
          if (undated.requireValue.isNotEmpty)
            ExpansionTile(
              // Sem as linhas que o ExpansionTile desenha ao abrir.
              shape: const Border(),
              collapsedShape: const Border(),
              title: SectionHeader(
                l10n.todayUndated,
                detail: '${undated.requireValue.length}',
                padding: EdgeInsets.zero,
              ),
              tilePadding: EdgeInsets.symmetric(horizontal: space.xl),
              childrenPadding: EdgeInsets.zero,
              children: tiles(undated.requireValue),
            ),
        ],
      );
    }

    return TabScaffold(
      title: weekdayName(today, lang: lang),
      subtitle: formatDayMonth(today, lang: lang),
      body: body,
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: l10n.tasksNew,
        onPressed: create,
        child: const Icon(AppIcons.add),
      ),
    );
  }
}

/// Um traço por tarefa do dia, cheio quando feita, e a contagem.
class _DayProgress extends StatelessWidget {
  const _DayProgress({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final space = context.space;
    final colors = context.colors;
    // Com muitas tarefas os traços sumiriam: vira uma barra só.
    const maxSegments = 14;
    return Padding(
      padding: EdgeInsets.fromLTRB(space.xl, space.sm, space.xl, space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (total > maxSegments)
            LinearProgressIndicator(
              value: done / total,
              minHeight: 8,
              borderRadius: context.radius.xsAll,
              backgroundColor: colors.surfaceContainerHigh,
            )
          else
            Row(
              children: [
                for (var i = 0; i < total; i++) ...[
                  if (i > 0) SizedBox(width: space.xs),
                  Expanded(
                    child: AnimatedContainer(
                      duration: context.motion.base,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i < done
                            ? colors.primary
                            : colors.surfaceContainerHigh,
                        borderRadius: context.radius.xsAll,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          SizedBox(height: space.sm),
          Text(
            done == total
                ? l10n.todayAllDone
                : l10n.todayProgress(done, total, total - done),
            style: context.text.bodyMedium!.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
