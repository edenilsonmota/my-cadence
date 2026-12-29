import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/l10n/l10n.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/dates.dart';
import '../../calendar/timeline_view.dart'
    show EntryChip, NarrowBlockTime, narrowBlock;
import '../domain/google_event.dart';
import '../google_calendar_providers.dart';
import 'google_event_sheet.dart';

/// Tons da agenda [calendarId]: a cor do app mais parecida com a do Google.
Tones googleTones(BuildContext context, WidgetRef ref, String calendarId) {
  final rgb = ref.watch(
    googleCalendarProvider.select(
      (s) =>
          s.value?.calendars.where((c) => c.id == calendarId).firstOrNull?.rgb,
    ),
  );
  return context.palette.of(PaletteKey.nearest(rgb));
}

String eventTitle(BuildContext context, GoogleEvent event) =>
    event.title.isEmpty ? context.l10n.googleEventUntitled : event.title;

/// Evento do Google na linha do tempo: claro, com uma barra da cor ao lado
/// (as tarefas são cheias). Não arrasta.
class GoogleEventBlock extends ConsumerWidget {
  const GoogleEventBlock({required this.event, super.key});

  final GoogleEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tones = googleTones(context, ref, event.calendarId);
    final title = eventTitle(context, event);
    final time = '${formatTime(event.start)}–${formatTime(event.end)}';
    return Semantics(
      button: true,
      label: '$title, $time, Google Agenda',
      excludeSemantics: true,
      child: Material(
        color: tones.tint,
        borderRadius: context.radius.smAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showGoogleEventSheet(context, event),
          child: LayoutBuilder(
            builder: (context, box) {
              final roomy = box.maxHeight >= 34;
              if (box.maxWidth < narrowBlock) {
                return DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(color: tones.strong, width: 2),
                    ),
                  ),
                  child: NarrowBlockTime(
                    time: event.start,
                    color: tones.onTint,
                  ),
                );
              }
              return Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: tones.strong, width: 3),
                  ),
                ),
                padding: EdgeInsets.fromLTRB(
                  box.maxWidth >= 120 ? 8 : 4,
                  roomy ? 5 : 1,
                  2,
                  0,
                ),
                // Bloco curto: o texto pode passar da altura e é recortado.
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: roomy ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelLarge!.copyWith(
                          color: tones.onTint,
                        ),
                      ),
                      if (roomy)
                        Text(
                          box.maxWidth >= 120 ? time : formatTime(event.start),
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: context.text.labelSmall!.copyWith(
                            color: tones.onTint.withValues(alpha: 0.85),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Evento de dia inteiro e item da visão Mês, no mesmo tamanho do
/// [EntryChip].
class GoogleEventChip extends ConsumerWidget {
  const GoogleEventChip({required this.event, this.dense = false, super.key});

  final GoogleEvent event;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tones = googleTones(context, ref, event.calendarId);
    final base = dense ? context.type.micro : context.text.labelSmall!;
    final chip = Material(
      color: tones.tint,
      borderRadius: context.radius.xsAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Na grade do mês, o toque é do dia.
        onTap: dense ? null : () => showGoogleEventSheet(context, event),
        child: Container(
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: tones.strong, width: dense ? 2 : 3),
            ),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: dense ? 2 : 4,
            vertical: dense ? 0 : 3,
          ),
          child: Text(
            eventTitle(context, event),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: base.copyWith(color: tones.onTint),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: dense
          ? SizedBox(height: EntryChip.denseHeight - 2, child: chip)
          : chip,
    );
  }
}
