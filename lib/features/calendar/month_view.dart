import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../core/calendar_layout.dart';
import '../../core/dates.dart';
import '../google_calendar/domain/google_event.dart';
import '../google_calendar/google_calendar_providers.dart';
import '../google_calendar/presentation/google_event_views.dart';
import '../tasks/task_appearance.dart';
import '../tasks/task_providers.dart';
import 'calendar_entries.dart';
import 'calendar_providers.dart';
import 'timeline_view.dart';

/// Grade 7×N do mês de [month]. Com espaço ([dots] falso), os nomes de até 3
/// itens por dia e "+N"; no celular, uma bolinha por item. Tocar escolhe o dia.
class MonthView extends ConsumerWidget {
  const MonthView({
    required this.month,
    required this.onSelectDay,
    this.dots = false,
    super.key,
  });

  /// O dia escolhido; a grade é a do mês dele.
  final DateTime month;
  final ValueChanged<DateTime> onSelectDay;
  final bool dots;

  static const maxChips = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = monthGridDays(month);
    final range = (from: days.first, to: addDays(days.last, 1));
    final entries =
        ref.watch(calendarEntriesProvider(range)).value ??
        const <CalendarEntry>[];
    final google = ref.watch(googleEventsProvider(range));
    final resolver = ref.watch(appearanceResolverProvider);
    final today = ref.watch(todayProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final weekdays = weekdaysShortFor(context.lang);
    return Column(
      children: [
        Row(
          children: [
            for (final name in weekdays)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall!.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Divider(height: 1),
        for (var w = 0; w < days.length; w += 7)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final day in days.sublist(w, w + 7))
                  Expanded(
                    child: _DayCell(
                      day: day,
                      inMonth: day.month == month.month,
                      isToday: isSameDay(day, today),
                      selected: isSameDay(day, month),
                      dots: dots,
                      entries: [
                        for (final e in entries)
                          if (e.occursOn(day)) e,
                      ],
                      events: [
                        for (final e in google)
                          if (e.occursOn(day)) e,
                      ],
                      resolver: resolver,
                      onTap: () => onSelectDay(day),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayCell extends ConsumerWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isToday,
    required this.selected,
    required this.dots,
    required this.entries,
    required this.events,
    required this.resolver,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isToday;
  final bool selected;
  final bool dots;
  final List<CalendarEntry> entries;
  final List<GoogleEvent> events;
  final AppearanceResolver resolver;
  final VoidCallback onTap;

  /// O número do dia: o escolhido cheio, hoje na cor de destaque.
  Widget _number(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: dots ? 28 : 21,
      height: dots ? 28 : 21,
      alignment: Alignment.center,
      decoration: selected
          ? BoxDecoration(color: colors.primary, shape: BoxShape.circle)
          : null,
      child: Text(
        '${day.day}',
        style: (dots ? context.text.titleSmall! : context.text.labelMedium!)
            .copyWith(
              color: selected
                  ? colors.onPrimary
                  : isToday
                  ? colors.primary
                  : colors.onSurface,
            ),
      ),
    );
  }

  /// Uma bolinha por item, até [MonthView.maxChips]; com mais, um "+".
  Widget _dotCell(BuildContext context, WidgetRef ref) {
    Color dot(CalendarEntry e) => e.done
        ? context.colors.outlineVariant
        : e.missed
        ? context.palette.danger.strong
        : entryTones(context, e.task, resolver).strong;
    final items = [
      for (final e in entries)
        if (!e.isRoutine) dot(e),
      for (final e in events) googleTones(context, ref, e.calendarId).strong,
      for (final e in entries)
        if (e.isRoutine) dot(e),
    ];
    return Semantics(
      button: true,
      selected: selected,
      label: '${day.day}, ${context.l10n.agendaDayItems(items.length)}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: context.radius.mdAll,
        onTap: onTap,
        child: Opacity(
          opacity: inMonth ? 1 : 0.45,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _number(context),
              SizedBox(
                height: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final color in items.take(MonthView.maxChips))
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                    if (items.length > MonthView.maxChips)
                      Text('+', style: context.type.micro),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (dots) return _dotCell(context, ref);
    final scheme = Theme.of(context).colorScheme;
    // O que é só daquele dia antes das rotinas, que se repetem e tomariam os
    // lugares; em cada grupo, dia inteiro primeiro e depois por horário.
    List<Widget> chips({required bool routines}) => [
      for (final allDay in [true, false])
        for (final e in entries)
          if (e.allDay == allDay && e.isRoutine == routines)
            EntryChip(
              entry: e,
              tones: entryTones(context, e.task, resolver),
              dense: true,
            ),
    ];
    final sorted = <Widget>[
      ...chips(routines: false),
      for (final allDay in [true, false])
        for (final e in events)
          if (e.allDay == allDay) GoogleEventChip(event: e, dense: true),
      ...chips(routines: true),
    ];

    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: scheme.outlineVariant, width: 0.5),
            bottom: BorderSide(color: scheme.outlineVariant, width: 0.5),
          ),
        ),
        padding: const EdgeInsets.all(2),
        child: LayoutBuilder(
          builder: (context, box) {
            // Quantos itens cabem: se não couberem todos, um lugar vira "+N".
            const header = 25.0, more = 14.0, chip = EntryChip.denseHeight;
            final room = box.maxHeight - header;
            final fitAll = (room / chip).floor();
            final shown =
                sorted.length <= MonthView.maxChips && sorted.length <= fitAll
                ? sorted.length
                : ((room - more) / chip).floor().clamp(0, MonthView.maxChips);
            final extra = sorted.length - shown;
            return Opacity(
              opacity: inMonth ? 1 : 0.45,
              // Sem rolagem: só evita o aviso de estouro com fonte grande.
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: _number(context)),
                    const SizedBox(height: 2),
                    ...sorted.take(shown),
                    if (extra > 0)
                      SizedBox(
                        height: more,
                        child: Text(
                          '+$extra',
                          textAlign: TextAlign.center,
                          style: context.type.micro,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
