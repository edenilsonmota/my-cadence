import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../data/db/enums.dart';
import '../../shared/widgets/form_controls.dart';
import '../google_calendar/domain/google_event.dart';
import '../google_calendar/google_calendar_providers.dart';
import '../google_calendar/presentation/google_event_sheet.dart';
import '../google_calendar/presentation/google_event_views.dart';
import '../tasks/task_providers.dart';
import '../tasks/widgets/task_tile.dart';
import 'calendar_entries.dart';
import 'calendar_providers.dart';
import 'timeline_view.dart' show openCalendarEntry;

/// Tudo o que há em [day], sem esconder nada: o que não tem horário primeiro,
/// depois por hora. É a lista embaixo (ou ao lado) da Semana e do Mês.
class DayPane extends ConsumerWidget {
  const DayPane({
    required this.day,
    required this.range,
    this.onOpenDay,
    super.key,
  });

  final DateTime day;

  /// O intervalo já carregado pela visão, que contém [day].
  final DateRange range;

  /// Vai para a visão Dia (nula quando já se está nela).
  final ValueChanged<DateTime>? onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final rows = _rows(ref, day, range);
    final date = formatDate(day, today, lang: context.lang);
    final title = isSameDay(day, today)
        ? '${formatRelative(day, today, lang: context.lang)}, $date'
        : upperFirst(date);
    final space = context.space;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(space.xl, space.xs, space.sm, 0),
          child: Row(
            children: [
              Expanded(child: Text(title, style: context.text.titleSmall)),
              if (onOpenDay case final open?)
                TextButton(
                  onPressed: () => open(day),
                  child: Text(context.l10n.agendaOpenDay),
                )
              else
                const SizedBox(height: 48),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.only(
              bottom: space.lg + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              ...rows.untimed,
              ...rows.timed,
              if (rows.untimed.isEmpty && rows.timed.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: space.xl,
                    vertical: space.sm,
                  ),
                  child: Text(
                    context.l10n.agendaEmptyDay,
                    style: context.text.bodyMedium!.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// O que não tem horário em [day], na visão Dia: todos os itens, com rolagem
/// própria se passarem da altura dada. Some quando não há nenhum.
class UntimedList extends ConsumerWidget {
  const UntimedList({required this.day, required this.range, super.key});

  final DateTime day;
  final DateRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = _rows(ref, day, range).untimed;
    if (rows.isEmpty) return const SizedBox.shrink();
    final space = context.space;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(space.xl, space.xs, space.xl, space.xs),
          child: Text(
            context.l10n.agendaUntimed(rows.length),
            style: context.text.labelMedium!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.only(bottom: space.sm),
            children: rows,
          ),
        ),
      ],
    );
  }
}

({List<Widget> untimed, List<Widget> timed}) _rows(
  WidgetRef ref,
  DateTime day,
  DateRange range,
) {
  final entries = entriesOfDay(
    ref.watch(calendarEntriesProvider(range)).value ?? const [],
    day,
  );
  final events = [
    for (final e in ref.watch(googleEventsProvider(range)))
      if (e.occursOn(day)) e,
  ];
  final timed = <(DateTime, Widget)>[
    for (final e in entries.timed) (e.start, _EntryRow(e)),
    for (final e in events)
      if (!e.allDay) (e.start, _EventRow(e)),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return (
    untimed: [
      // O que falta fazer antes do que já foi feito.
      for (final closed in [false, true])
        for (final e in entries.allDay)
          if ((e.done || e.missed) == closed) _EntryRow(e),
      for (final e in events)
        if (e.allDay) _EventRow(e),
    ],
    timed: [for (final (_, row) in timed) row],
  );
}

class _EntryRow extends ConsumerWidget {
  const _EntryRow(this.entry);

  final CalendarEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final task = entry.task;
    final tones = entryTones(
      context,
      task,
      ref.watch(appearanceResolverProvider),
    );
    final fromHistory = entry.completionId != null;
    // Só a ocorrência atual da rotina pode ser concluída: as seguintes ainda
    // são previsão, e as passadas ficam no histórico.
    final Widget leading;
    if (entry.missed) {
      leading = Icon(AppIcons.close, color: context.palette.danger.strong);
    } else if (entry.virtual) {
      leading = Icon(AppIcons.repeat, color: tones.strong);
    } else {
      final mark = CheckMark(
        selected: entry.done,
        color: entry.done ? null : tones.strong,
      );
      leading = fromHistory
          ? mark
          : Semantics(
              checked: entry.done,
              button: true,
              label: entry.done ? l10n.actionReopen : l10n.actionComplete,
              child: InkResponse(
                radius: 22,
                onTap: () =>
                    toggleDone(ScaffoldMessenger.of(context), ref, task),
                child: Center(child: mark),
              ),
            );
    }
    final closed = task.status == TaskStatus.feita || entry.done;
    return _Row(
      leading: leading,
      title: task.title,
      time: entry.allDay
          ? null
          : task.startAt == null ||
                task.dueAt == null ||
                task.startAt == task.dueAt
          ? formatTime(entry.start)
          : '${formatTime(entry.start)}–${formatTime(entry.end)}',
      closed: closed,
      onTap: () => openCalendarEntry(context, ref, entry),
    );
  }
}

class _EventRow extends ConsumerWidget {
  const _EventRow(this.event);

  final GoogleEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Row(
    leading: Icon(
      AppIcons.agenda,
      color: googleTones(context, ref, event.calendarId).strong,
    ),
    title: eventTitle(context, event),
    time: event.allDay
        ? null
        : '${formatTime(event.start)}–${formatTime(event.end)}',
    onTap: () => showGoogleEventSheet(context, event),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.leading,
    required this.title,
    required this.onTap,
    this.time,
    this.closed = false,
  });

  final Widget leading;
  final String title;
  final String? time;
  final bool closed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    return InkWell(
      onTap: onTap,
      child: Padding(
        // O marcador tem 44 de toque e 24 visíveis: 10 de folga.
        padding: EdgeInsets.only(left: space.xl - 10, right: space.xl),
        child: Row(
          children: [
            SizedBox.square(dimension: 44, child: Center(child: leading)),
            SizedBox(width: space.xs),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyLarge!.copyWith(
                  color: closed ? colors.onSurfaceVariant : null,
                  decoration: closed ? TextDecoration.lineThrough : null,
                  decorationColor: colors.onSurfaceVariant,
                ),
              ),
            ),
            if (time != null) ...[
              SizedBox(width: space.md),
              Text(
                time!,
                style: context.text.bodyMedium!.tabular.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
