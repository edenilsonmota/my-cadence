import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/shell_scope.dart';
import '../../app/theme/app_theme.dart';
import '../../core/calendar_layout.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/tab_scaffold.dart';
import '../tasks/task_providers.dart';
import 'calendar_entries.dart';
import 'calendar_providers.dart';
import 'day_list.dart';
import 'month_view.dart';
import 'timeline_view.dart';

/// Largura a partir da qual a lista do dia fica ao lado (abaixo, embaixo).
const _sideBySide = 700.0;
const _paneWidth = 300.0;

/// Aba Agenda: visões Dia, Semana e Mês.
class AgendaPage extends ConsumerWidget {
  const AgendaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(calendarSettingsProvider).value ?? const CalendarSettings();
    final day = ref.watch(calendarDayProvider);
    final mode = settings.mode;

    final days = switch (mode) {
      CalendarMode.dia => [day],
      CalendarMode.semana => [
        for (var i = 0; i < 7; i++) addDays(weekStart(day), i),
      ],
      CalendarMode.mes => monthGridDays(day),
    };
    final range = (from: days.first, to: addDays(days.last, 1));
    final select = ref.read(calendarDayProvider.notifier).show;

    void setMode(CalendarMode m) => ref
        .read(settingsRepositoryProvider)
        .setString(CalendarSettings.modeKey, m.name);

    void openDay(DateTime d) {
      ref.read(calendarDayProvider.notifier).show(d);
      setMode(CalendarMode.dia);
    }

    void step(int direction) {
      final notifier = ref.read(calendarDayProvider.notifier);
      if (mode == CalendarMode.mes) {
        // No mês de hoje, já escolhe hoje; nos outros, o dia 1.
        final month = DateTime(day.year, day.month + direction);
        final today = ref.read(todayProvider);
        notifier.show(
          today.year == month.year && today.month == month.month
              ? today
              : month,
        );
      } else {
        notifier.show(addDays(day, direction * days.length));
      }
    }

    final l10n = context.l10n;
    final lang = context.lang;
    // Ano só quando não é o atual (e aí o mês abreviado, para caber).
    final thisYear = ref.watch(todayProvider).year == day.year;
    final title = thisYear
        ? monthNamesFor(lang)[day.month - 1]
        : '${monthsShortFor(lang)[day.month - 1]} ${day.year}';
    final isTab = ShellScope.isTab(context);
    final theme = Theme.of(context);
    return Theme(
      // A faixa de baixo usa a largura toda (o padrão para em 640).
      data: theme.copyWith(
        bottomSheetTheme: theme.bottomSheetTheme.copyWith(
          constraints: const BoxConstraints(),
        ),
      ),
      child: Scaffold(
        appBar: TabAppBar(
          title: title[0].toUpperCase() + title.substring(1),
          onTitleTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: day,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
              helpText: l10n.agendaGoToDate,
            );
            if (picked != null) {
              ref.read(calendarDayProvider.notifier).show(picked);
            }
          },
          actions: [
            IconButton(
              tooltip: l10n.actionSearch,
              icon: const Icon(AppIcons.search),
              onPressed: () async {
                final found = await showSearch<DateTime?>(
                  context: context,
                  delegate: _TaskSearch(
                    searchFieldLabel: l10n.agendaSearchTask,
                  ),
                );
                if (found != null) openDay(found);
              },
            ),
            // Só quando se saiu de hoje, para o título ter espaço.
            if (!isSameDay(day, ref.watch(todayProvider)))
              IconButton(
                tooltip: l10n.agendaGoToday,
                icon: const Icon(AppIcons.goToday),
                onPressed: () => ref
                    .read(calendarDayProvider.notifier)
                    .show(ref.read(todayProvider)),
              ),
            if (mode != CalendarMode.mes)
              IconButton(
                tooltip: l10n.agendaCompletedPomodoros,
                isSelected: settings.showPomodoros,
                icon: const Icon(AppIcons.pomodoro),
                selectedIcon: Icon(
                  AppIcons.pomodoroActive,
                  color: theme.colorScheme.primary,
                ),
                onPressed: () => ref
                    .read(settingsRepositoryProvider)
                    .setString(
                      CalendarSettings.pomodorosKey,
                      '${!settings.showPomodoros}',
                    ),
              ),
          ],
        ),
        // Na aba, criar fica no meio da barra.
        floatingActionButton: isTab
            ? null
            : FloatingActionButton(
                heroTag: null,
                tooltip: l10n.tasksNew,
                onPressed: () => context.push(Routes.newTask(date: day)),
                child: const Icon(AppIcons.add),
              ),
        bottomSheet: mode == CalendarMode.dia ? const _NextTaskSheet() : null,
        body: GestureDetector(
          // Deslizar para os lados troca de período.
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() > 300) step(v < 0 ? 1 : -1);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 420),
                  padding: EdgeInsets.fromLTRB(
                    context.space.xl,
                    0,
                    context.space.xl,
                    context.space.sm,
                  ),
                  child: SegmentRow<CalendarMode>(
                    options: [
                      (CalendarMode.dia, l10n.agendaDay),
                      (CalendarMode.semana, l10n.agendaWeek),
                      (CalendarMode.mes, l10n.agendaMonth),
                    ],
                    selected: mode,
                    onSelected: setMode,
                  ),
                ),
              ),
              if (mode == CalendarMode.dia)
                _WeekStrip(
                  selected: day,
                  today: ref.watch(todayProvider),
                  onSelect: select,
                ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => _content(
                    context,
                    box,
                    mode: mode,
                    day: day,
                    days: days,
                    range: range,
                    onSelect: select,
                    onOpenDay: openDay,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A visão e a lista do dia: lado a lado com espaço, senão uma sob a outra.
  Widget _content(
    BuildContext context,
    BoxConstraints box, {
    required CalendarMode mode,
    required DateTime day,
    required List<DateTime> days,
    required DateRange range,
    required ValueChanged<DateTime> onSelect,
    required ValueChanged<DateTime> onOpenDay,
  }) {
    final side = box.maxWidth >= _sideBySide;
    final pane = DayPane(
      day: day,
      range: range,
      onOpenDay: mode == CalendarMode.dia ? null : onOpenDay,
    );
    final timeline = TimelineView(
      days: days,
      selected: day,
      onSelectDay: onSelect,
    );

    if (side) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: mode == CalendarMode.mes
                ? MonthView(month: day, onSelectDay: onSelect)
                : timeline,
          ),
          const VerticalDivider(width: 1),
          SizedBox(width: _paneWidth, child: pane),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (mode) {
        CalendarMode.dia => [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: box.maxHeight * 0.45),
            child: UntimedList(day: day, range: range),
          ),
          Expanded(child: timeline),
        ],
        CalendarMode.semana => [
          Expanded(flex: 5, child: timeline),
          const Divider(height: 1),
          Expanded(flex: 4, child: pane),
        ],
        CalendarMode.mes => [
          SizedBox(
            // Nomes dos dias e uma linha por semana.
            height: (28 + days.length / 7 * 46).clamp(0, box.maxHeight * 0.65),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: context.space.md),
              child: MonthView(month: day, onSelectDay: onSelect, dots: true),
            ),
          ),
          const Divider(height: 1),
          Expanded(child: pane),
        ],
      },
    );
  }
}

/// A semana do dia aberto; tocar num dia vai para ele.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selected,
    required this.today,
    required this.onSelect,
  });

  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final names = weekdaysShortFor(context.lang);
    final monday = weekStart(selected);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.space.md,
        0,
        context.space.md,
        context.space.sm,
      ),
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            () {
              final day = addDays(monday, i);
              final on = isSameDay(day, selected);
              final color = on
                  ? colors.onPrimary
                  : isSameDay(day, today)
                  ? colors.primary
                  : null;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: on,
                  child: Material(
                    type: on ? MaterialType.canvas : MaterialType.transparency,
                    color: on ? colors.primary : null,
                    borderRadius: context.radius.lgAll,
                    child: InkWell(
                      borderRadius: context.radius.lgAll,
                      onTap: () => onSelect(day),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: context.space.sm,
                        ),
                        child: Column(
                          children: [
                            Text(
                              names[i],
                              style: context.text.labelMedium!.copyWith(
                                color: color ?? colors.onSurfaceVariant,
                              ),
                            ),
                            SizedBox(height: context.space.xxs),
                            Text(
                              '${day.day}',
                              style: context.text.titleMedium!.tabular.copyWith(
                                color: color ?? colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }(),
        ],
      ),
    );
  }
}

/// "Próxima tarefa em X min", sobre a linha do tempo.
class _NextTaskSheet extends ConsumerWidget {
  const _NextTaskSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(tickerProvider.select((t) => t.value?.minute));
    final today = ref.watch(todayProvider);
    final now = ref.watch(clockProvider)();
    final entries =
        ref
            .watch(
              calendarEntriesProvider((from: today, to: addDays(today, 1))),
            )
            .value ??
        const <CalendarEntry>[];
    final next = nextUpcoming(entries, now);
    if (next == null) return const SizedBox.shrink();

    // Arredonda para cima: faltando 30 s, mostra "1 min".
    final minutes = (next.start.difference(now).inSeconds + 59) ~/ 60;
    final wait = minutes < 60
        ? '$minutes min'
        : '${minutes ~/ 60} h${minutes % 60 == 0 ? '' : ' ${two(minutes % 60)}'}';
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHigh,
      child: InkWell(
        onTap: () => context.push(Routes.task(next.task.id)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Icon(AppIcons.time, size: 20, color: scheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${context.l10n.agendaNextTaskIn(wait)}\n',
                      ),
                      TextSpan(
                        text: '${formatTime(next.start)} · ${next.task.title}',
                        style: Theme.of(context).textTheme.bodySmall!
                            .copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Busca tarefas com data; escolher uma abre o dia dela na agenda.
class _TaskSearch extends SearchDelegate<DateTime?> {
  _TaskSearch({required super.searchFieldLabel});

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(
        tooltip: context.l10n.actionClear,
        icon: const Icon(AppIcons.close),
        onPressed: () => query = '',
      ),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    tooltip: context.l10n.actionBack,
    icon: const Icon(AppIcons.back),
    onPressed: () => close(context, null),
  );

  @override
  Widget buildResults(BuildContext context) => _results();

  @override
  Widget buildSuggestions(BuildContext context) => _results();

  Widget _results() => Consumer(
    builder: (context, ref, _) {
      final l10n = context.l10n;
      final lang = context.lang;
      final tasks = ref.watch(allTasksProvider).value ?? const <Task>[];
      final now = ref.watch(clockProvider)();
      final q = _fold(query.trim());
      final found =
          [
            for (final t in tasks)
              if ((t.startAt ?? t.dueAt) != null &&
                  (q.isEmpty || _fold(t.title).contains(q)))
                t,
          ]..sort(
            (a, b) => (a.startAt ?? a.dueAt)!.compareTo(b.startAt ?? b.dueAt!),
          );
      if (found.isEmpty) {
        return Center(child: Text(l10n.agendaNoDatedTasks));
      }
      return ListView(
        children: [
          for (final t in found)
            ListTile(
              title: Text(t.title),
              subtitle: Text(
                formatRelative(
                  t.startAt ?? t.dueAt!,
                  now,
                  withTime: t.hasTime,
                  lang: lang,
                ),
              ),
              onTap: () => close(context, t.startAt ?? t.dueAt),
            ),
        ],
      );
    },
  );
}

/// Minúsculas e sem acentos, para buscar "acao" e achar "Ação".
String _fold(String s) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const to = 'aaaaaeeeeiiiiooooouuuuc';
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    out.write(i < 0 ? ch : to[i]);
  }
  return out.toString();
}
