import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/l10n/l10n.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/google_calendar_icon.dart';
import '../../../core/dates.dart';
import '../../../core/recurrence.dart';
import '../../tasks/task_draft.dart';
import '../../tasks/task_providers.dart';
import '../domain/google_event.dart';
import '../domain/google_import.dart';
import '../google_calendar_providers.dart';
import 'google_event_views.dart';

/// Detalhes de um evento do Google, só para consulta, e "Importar", que abre
/// a tarefa nova já preenchida para conferir e criar.
Future<void> showGoogleEventSheet(
  BuildContext context,
  GoogleEvent event,
) async {
  final router = GoRouter.of(context);
  final draft = await showModalBottomSheet<TaskDraft>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    // A agenda libera a largura das faixas dela; aqui vale a de leitura.
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _EventSheet(event),
  );
  if (draft != null) await router.push(Routes.newTask(), extra: draft);
}

class _EventSheet extends ConsumerWidget {
  const _EventSheet(this.event);

  final GoogleEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final muted = context.colors.onSurfaceVariant;
    final today = ref.watch(todayProvider);
    final calendar = ref
        .watch(googleCalendarProvider)
        .value
        ?.calendars
        .where((c) => c.id == event.calendarId)
        .firstOrNull;
    final description = plainText(event.description ?? '');
    final location = event.location?.trim() ?? '';

    // Evento que se repete: a regra vem do Google ao abrir a folha.
    final series = event.seriesId == null
        ? null
        : ref.watch(
            googleSeriesProvider((
              calendarId: event.calendarId,
              seriesId: event.seriesId!,
            )),
          );
    final rule = switch (series) {
      AsyncData(:final value) => importableRule(value, event, today: today),
      _ => null,
    };
    final ready = series == null || series.hasValue;
    final what = series == null
        ? l10n.googleEventBecomesTask
        : series.hasError
        ? l10n.googleEventRepeatFailed
        : !series.hasValue
        ? l10n.googleEventReadingRepeat
        : rule == null
        ? l10n.googleEventOnlyThisDate
        : l10n.googleEventBecomesRoutine(_ruleText(rule, context.lang));

    Widget line(Widget leading, String text) => Padding(
      padding: EdgeInsets.only(top: space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          leading,
          SizedBox(width: space.md),
          Expanded(child: Text(text, style: context.text.bodyLarge)),
        ],
      ),
    );
    Widget icon(IconData icon) =>
        Icon(icon, size: AppIconSize.standard, color: muted);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(space.xl, 0, space.xl, space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              eventTitle(context, event),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.text.headlineMedium,
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    line(
                      icon(AppIcons.time),
                      eventWhen(event, today, context.lang),
                    ),
                    if (calendar != null)
                      line(
                        SizedBox.square(
                          dimension: AppIconSize.standard,
                          child: Center(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: googleTones(
                                  context,
                                  ref,
                                  event.calendarId,
                                ).strong,
                              ),
                            ),
                          ),
                        ),
                        calendar.name,
                      ),
                    if (location.isNotEmpty)
                      line(icon(AppIcons.place), location),
                    if (description.isNotEmpty)
                      line(icon(AppIcons.info), description),
                    line(
                      const GoogleCalendarIcon(size: AppIconSize.standard),
                      l10n.googleEventReadOnly,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: space.xl),
            Text(what, style: context.text.bodyMedium!.copyWith(color: muted)),
            SizedBox(height: space.md),
            FilledButton(
              onPressed: ready
                  ? () => Navigator.of(context).pop(
                      draftFromEvent(
                        event,
                        rule: rule,
                        today: today,
                        untitled: l10n.googleEventUntitled,
                        locationLabel: l10n.googleEventLocation,
                      ),
                    )
                  : null,
              child: Text(l10n.googleEventImport),
            ),
          ],
        ),
      ),
    );
  }

  /// No meio da frase: "toda semana: seg".
  static String _ruleText(RecurrenceRule rule, String lang) {
    final text = rule.describe(lang: lang);
    return text[0].toLowerCase() + text.substring(1);
  }
}

/// "Amanhã, 14:00–15:00", "25/12/2026" ou "20/12 a 26/12".
String eventWhen(GoogleEvent event, DateTime today, String lang) {
  String day(DateTime d) {
    final text = formatRelative(d, today, lang: lang);
    return text[0].toUpperCase() + text.substring(1);
  }

  final last = event.allDay ? addDays(event.end, -1) : event.end;
  if (event.allDay) {
    return isSameDay(event.start, last)
        ? day(event.start)
        : '${day(event.start)} – ${formatRelative(last, today, lang: lang)}';
  }
  final start = '${day(event.start)}, ${formatTime(event.start)}';
  if (event.end == event.start) return start;
  return isSameDay(event.start, last)
      ? '$start–${formatTime(last)}'
      : '$start – ${formatRelative(last, today, lang: lang)}, '
            '${formatTime(last)}';
}
