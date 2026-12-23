import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/nav_tabs.dart';
import '../../app/nav_tabs_providers.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../shared/widgets/bar_chart.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/insight_card.dart';
import '../../shared/widgets/tab_scaffold.dart';
import '../tasks/hub/hub_stats.dart' show formatDuration;
import '../tasks/task_providers.dart';
import 'daily_goals.dart';
import 'daily_goals_providers.dart';
import 'insight_text.dart';
import 'insights.dart';
import 'stats_logic.dart';
import 'stats_providers.dart';

/// Métricas: um período no topo vale para a tela inteira.
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final period = ref.watch(statsPeriodProvider);
    return TabScaffold(
      title: l10n.navStats,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          space.xl,
          space.sm,
          space.xl,
          space.xxxl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          SegmentRow<StatsPeriod>(
            options: [
              (StatsPeriod.semana, l10n.statsPeriodWeek),
              (StatsPeriod.mes, l10n.statsPeriodMonth),
              (StatsPeriod.semestre, l10n.statsPeriodHalfYear),
            ],
            selected: period,
            onSelected: ref.read(statsPeriodProvider.notifier).set,
          ),
          SizedBox(height: space.xl),
          _Insights(period: period, key: ValueKey((period, 'insights'))),
          // Outro período = outras barras: a escolhida não vale mais.
          _Focus(period: period, key: ValueKey(period)),
          const _WhereTime(),
          const _Routines(),
          const _Planned(),
        ],
      ),
    );
  }
}

// ─── Peças comuns ────────────────────────────────────────────────────────────

class _Title extends StatelessWidget {
  const _Title(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.space.xxxl),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(child: Text(text, style: context.text.titleLarge)),
          ?action,
        ],
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.space.md),
    child: Text(
      text,
      style: context.text.bodyMedium!.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
    ),
  );
}

// ─── O que mudou ─────────────────────────────────────────────────────────────

/// O card que comenta o período (regras de `insights.dart`, no aparelho).
class _Insights extends ConsumerStatefulWidget {
  const _Insights({required this.period, super.key});

  final StatsPeriod period;

  @override
  ConsumerState<_Insights> createState() => _InsightsState();
}

class _InsightsState extends ConsumerState<_Insights> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final period = widget.period;
    final sessions = ref.watch(statsSessionsProvider).value;
    final completions = ref.watch(statsCompletionsProvider).value;
    final tasks = ref.watch(allTasksProvider).value;
    final tags = ref.watch(tagsProvider).value;
    final links = ref.watch(tagIdsByTaskProvider).value;
    // Sem tudo carregado, as frases mudariam enquanto a pessoa lê.
    if (sessions == null ||
        completions == null ||
        tasks == null ||
        tags == null ||
        links == null) {
      return const SizedBox.shrink();
    }
    final names = {for (final t in tags) t.id: t.name};
    final today = ref.watch(todayProvider);
    final pages = insightPages(
      buildInsights(
        period: period,
        today: today,
        now: ref.watch(clockProvider)(),
        tasks: tasks,
        sessions: sessions,
        completions: completions,
        tagsOf: links,
        tagIds: names.keys.toSet(),
        goalMinutes: ref.watch(dailyGoalsProvider).value?.focusMinutes ?? 0,
      ),
      today,
    );
    final page = pages.isEmpty
        ? const <Insight>[]
        : pages[_page % pages.length];
    // Com um foco em andamento, não há o que iniciar.
    final running = sessions.any((s) => s.endedAt == null);
    final action = page
        .map((x) => x.action)
        .nonNulls
        .where((a) => a != InsightAction.focus || !running)
        .firstOrNull;
    return Padding(
      padding: EdgeInsets.only(bottom: context.space.xl),
      child: InsightCard(
        title: switch (period) {
          StatsPeriod.semana => l10n.insightTitleWeek,
          StatsPeriod.mes => l10n.insightTitleMonth,
          StatsPeriod.semestre => l10n.insightTitleHalfYear,
        },
        lines: page.isEmpty
            ? [l10n.insightEmpty]
            : [
                for (final x in page)
                  insightText(
                    x,
                    l10n: l10n,
                    lang: context.lang,
                    period: period,
                    today: today,
                    tagName: (id) => names[id]!,
                  ),
              ],
        actionLabel: switch (action) {
          InsightAction.focus => l10n.statsStartFocus,
          InsightAction.reschedule => l10n.rescheduleAction,
          null => null,
        },
        onAction: () => switch (action!) {
          InsightAction.focus => openNavTab(
            context,
            ref.read(navTabsProvider),
            NavTab.pomodoro,
          ),
          InsightAction.reschedule => context.push(Routes.weekReview),
        },
        onMore: pages.length < 2 ? null : () => setState(() => _page++),
      ),
    );
  }
}

// ─── Foco ────────────────────────────────────────────────────────────────────

class _Focus extends ConsumerStatefulWidget {
  const _Focus({required this.period, super.key});

  final StatsPeriod period;

  @override
  ConsumerState<_Focus> createState() => _FocusState();
}

class _FocusState extends ConsumerState<_Focus> {
  /// Barra tocada: o número grande passa a ser o dela.
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.lang;
    final space = context.space;
    final colors = context.colors;
    final period = widget.period;
    final sessions = ref.watch(statsSessionsProvider).value ?? const [];
    final today = ref.watch(todayProvider);
    final now = ref.watch(clockProvider)();
    final goals = ref.watch(dailyGoalsProvider).value ?? const DailyGoals();

    final range = periodRange(period, today);
    final bars = periodBars(period, today);
    final totals = [
      for (final b in bars) focusBetween(sessions, b.from, b.to, now),
    ];
    final total = focusBetween(sessions, range.from, range.to, now);

    String barLabel(StatsRange b) => switch (period) {
      StatsPeriod.semana => weekdaysShortFor(lang)[b.from.weekday - 1],
      StatsPeriod.mes => switch (addDays(b.to, -1)) {
        final last when isSameDay(last, b.from) => '${last.day}',
        final last => '${b.from.day}–${last.day}',
      },
      StatsPeriod.semestre => monthsShortFor(lang)[b.from.month - 1],
    };
    String barName(StatsRange b) => switch (period) {
      StatsPeriod.semana => formatDate(b.from, today, lang: lang),
      StatsPeriod.mes =>
        '${barLabel(b)} ${monthsShortFor(lang)[b.from.month - 1]}',
      StatsPeriod.semestre =>
        '${monthNamesFor(lang)[b.from.month - 1]} ${b.from.year}',
    };

    final selected = _selected;
    final goal = period == StatsPeriod.semana && goals.hasFocus
        ? goals.focusMinutes
        : null;
    final daysSoFar = today.weekday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          selected != null
              ? barName(bars[selected])
              : switch (period) {
                  StatsPeriod.semana => l10n.statsFocusWeek,
                  StatsPeriod.mes => l10n.statsFocusMonth,
                  StatsPeriod.semestre => l10n.statsFocusHalfYear,
                },
          style: context.text.bodyLarge!.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatDuration(selected != null ? totals[selected] : total),
            style: context.type.hero,
          ),
        ),
        SizedBox(height: space.xl),
        if (total.inMinutes == 0)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              icon: const Icon(AppIcons.play),
              label: Text(l10n.statsStartFocus),
              onPressed: () => openNavTab(
                context,
                ref.read(navTabsProvider),
                NavTab.pomodoro,
              ),
            ),
          )
        else ...[
          SimpleBarChart(
            bars: [
              for (final (i, b) in bars.indexed)
                (
                  value: totals[i].inMinutes.toDouble(),
                  label: barLabel(b),
                  semantics: '${barName(b)}: ${formatDuration(totals[i])}',
                ),
            ],
            goal: goal?.toDouble(),
            selected: selected,
            onSelect: (i) =>
                setState(() => _selected = _selected == i ? null : i),
          ),
          if (goal != null)
            _Note(
              l10n.statsGoalLine(
                formatDuration(Duration(minutes: goal)),
                totals.where((t) => t.inMinutes >= goal).length,
                daysSoFar,
              ),
            ),
        ],
      ],
    );
  }
}

// ─── Onde foi o tempo ────────────────────────────────────────────────────────

class _WhereTime extends ConsumerWidget {
  const _WhereTime();

  static const _maxRows = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final colors = context.colors;
    final palette = context.palette;
    final sessions = ref.watch(statsSessionsProvider).value ?? const [];
    final group = ref.watch(focusGroupProvider);
    final today = ref.watch(todayProvider);
    final now = ref.watch(clockProvider)();
    final range = periodRange(ref.watch(statsPeriodProvider), today);
    final tasks = {
      for (final t in ref.watch(allTasksProvider).value ?? const <Task>[])
        t.id: t,
    };
    final tags = {
      for (final t in ref.watch(tagsProvider).value ?? const <Tag>[]) t.id: t,
    };
    final links = ref.watch(tagIdsByTaskProvider).value ?? const {};
    final parentOf = {for (final t in tasks.values) t.id: t.parentId};
    final resolver = ref.watch(appearanceResolverProvider);

    final all = focusBy(
      [
        for (final s in sessions)
          if (!s.startedAt.isBefore(range.from) &&
              s.startedAt.isBefore(range.to))
            s,
      ],
      (s) => switch (group) {
        FocusGroup.tarefa => [s.taskId],
        FocusGroup.tag => tagsWithAncestors(s.taskId, parentOf, links),
      },
      now,
    ).where((r) => r.total.inMinutes > 0).toList();
    final sum = all.fold(Duration.zero, (a, r) => a + r.total);

    String name(String? key) => switch (group) {
      FocusGroup.tarefa when key == null => l10n.pomodoroNoTask,
      FocusGroup.tarefa => tasks[key]?.title ?? l10n.statsDeletedTask,
      FocusGroup.tag when key == null => l10n.statsNoTag,
      FocusGroup.tag => tags[key]?.name ?? l10n.statsDeletedTag,
    };
    Color colorOf(String? key) {
      final colorKey = switch (group) {
        FocusGroup.tarefa when tasks[key] != null => resolver.colorKeyOf(
          tasks[key]!,
        ),
        FocusGroup.tag => tags[key]?.colorKey,
        _ => null,
      };
      return colorKey == null
          ? colors.outline
          : palette.byName(colorKey).strong;
    }

    final rows = [
      for (final r in all.take(_maxRows))
        (label: name(r.key), total: r.total, color: colorOf(r.key)),
      if (all.length > _maxRows)
        (
          label: l10n.statsOthers,
          total: all.skip(_maxRows).fold(Duration.zero, (a, r) => a + r.total),
          color: colors.outlineVariant,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(
          l10n.statsWhereTime,
          action: TextButton(
            onPressed: () => ref
                .read(focusGroupProvider.notifier)
                .set(
                  group == FocusGroup.tag ? FocusGroup.tarefa : FocusGroup.tag,
                ),
            child: Text(
              group == FocusGroup.tag ? l10n.statsByTask : l10n.statsByTag,
            ),
          ),
        ),
        if (rows.isEmpty)
          _Note(l10n.statsNoFocusGroup)
        else ...[
          SizedBox(height: space.sm),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final (i, r) in rows.indexed) ...[
                  if (i > 0) SizedBox(width: space.xs),
                  Expanded(
                    // Fatia mínima para continuar visível.
                    flex: math.max(
                      20,
                      r.total.inSeconds * 1000 ~/ sum.inSeconds,
                    ),
                    child: Container(
                      height: 20,
                      decoration: BoxDecoration(
                        color: r.color,
                        borderRadius: context.radius.smAll,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: space.sm),
          for (final r in rows)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: r.color,
                      borderRadius: context.radius.xsAll,
                    ),
                  ),
                  SizedBox(width: space.md),
                  Expanded(
                    child: Text(
                      r.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyLarge,
                    ),
                  ),
                  Text(
                    '${(r.total.inSeconds * 100 / sum.inSeconds).round()}%',
                    style: context.text.bodyLarge!.tabular.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(width: space.lg),
                  Text(
                    formatDuration(r.total),
                    style: context.text.titleMedium!.tabular,
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

// ─── Rotinas ─────────────────────────────────────────────────────────────────

class _Routines extends ConsumerWidget {
  const _Routines();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final today = ref.watch(todayProvider);
    final period = ref.watch(statsPeriodProvider);
    final range = periodRange(period, today);
    final rows = routineRows(
      ref.watch(allTasksProvider).value ?? const <Task>[],
      ref.watch(statsCompletionsProvider).value ?? const [],
      range,
      today,
    );
    final week = period == StatsPeriod.semana;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(l10n.statsRoutines),
        if (rows.isEmpty) _Note(l10n.statsNoRoutines),
        for (final row in rows) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  row.task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyLarge,
                ),
              ),
              SizedBox(width: space.md),
              if (row.done + row.missed > 0)
                Text(
                  l10n.statsRoutineOf(row.done, row.done + row.missed),
                  style: context.text.titleMedium!.tabular,
                ),
            ],
          ),
          SizedBox(height: space.sm),
          if (week)
            Row(
              children: [
                for (var i = 0; i < 7; i++) ...[
                  if (i > 0) SizedBox(width: space.xs),
                  Expanded(
                    child: _RoutineCell(row.days[addDays(range.from, i)]),
                  ),
                ],
              ],
            )
          else
            LinearProgressIndicator(
              value: row.done + row.missed == 0
                  ? 0
                  : row.done / (row.done + row.missed),
              minHeight: 14,
              borderRadius: context.radius.xsAll,
              backgroundColor: context.colors.surfaceContainerHigh,
            ),
          SizedBox(height: space.lg),
        ],
        if (rows.isNotEmpty && week) _Note(l10n.statsRoutineLegend),
      ],
    );
  }
}

class _RoutineCell extends StatelessWidget {
  const _RoutineCell(this.state);

  final RoutineDay? state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: 14,
      decoration: BoxDecoration(
        color: switch (state) {
          RoutineDay.feita => colors.primary,
          RoutineDay.perdida => colors.surfaceContainerHigh,
          _ => null,
        },
        border: state == RoutineDay.porVir
            ? Border.all(color: colors.outline, width: 1.5)
            : null,
        borderRadius: context.radius.xsAll,
      ),
    );
  }
}

// ─── Previsto e realizado ────────────────────────────────────────────────────

class _Planned extends ConsumerWidget {
  const _Planned();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final colors = context.colors;
    final late = context.palette.late.strong;
    final sessions = ref.watch(statsSessionsProvider).value ?? const [];
    final tasks = ref.watch(allTasksProvider).value ?? const <Task>[];
    final now = ref.watch(clockProvider)();
    final range = periodRange(
      ref.watch(statsPeriodProvider),
      ref.watch(todayProvider),
    );
    // Só as que tiveram foco no período; o tempo mostrado é o total delas.
    final active = {
      for (final r in estimatedVsDone(tasks, [
        for (final s in sessions)
          if (!s.startedAt.isBefore(range.from)) s,
      ], now))
        if (r.done.inMinutes > 0) r.task.id,
    };
    final rows = [
      for (final r in estimatedVsDone(tasks, sessions, now))
        if (active.contains(r.task.id)) r,
    ].take(8).toList();
    final muted = context.text.bodyMedium!.tabular.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(l10n.statsPlannedDone),
        if (rows.isEmpty) _Note(l10n.statsNoPlanned),
        for (final r in rows) ...[
          Text(
            r.task.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyLarge,
          ),
          Text(
            l10n.statsTook(formatDuration(r.done), formatDuration(r.estimated)),
            style: muted.copyWith(color: r.done > r.estimated ? late : null),
          ),
          SizedBox(height: space.sm),
          _PlannedBar(
            done: r.done,
            planned: r.estimated,
            color: r.done > r.estimated ? late : colors.primary,
          ),
          SizedBox(height: space.lg),
        ],
        if (rows.isNotEmpty) _Note(l10n.statsPlannedLegend),
      ],
    );
  }
}

/// Barra do tempo feito com um traço no tempo previsto.
class _PlannedBar extends StatelessWidget {
  const _PlannedBar({
    required this.done,
    required this.planned,
    required this.color,
  });

  final Duration done;
  final Duration planned;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scale = math.max(done.inSeconds, planned.inSeconds) * 1.05;
    return LayoutBuilder(
      builder: (context, box) => SizedBox(
        height: 22,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Container(
              height: 14,
              decoration: BoxDecoration(
                color: context.colors.surfaceContainer,
                borderRadius: context.radius.xsAll,
              ),
            ),
            Container(
              height: 14,
              width: box.maxWidth * done.inSeconds / scale,
              decoration: BoxDecoration(
                color: color,
                borderRadius: context.radius.xsAll,
              ),
            ),
            Positioned(
              left: box.maxWidth * planned.inSeconds / scale - 1.5,
              top: 0,
              bottom: 0,
              child: Container(
                width: 3,
                decoration: BoxDecoration(
                  color: context.colors.onSurface,
                  borderRadius: context.radius.xsAll,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
