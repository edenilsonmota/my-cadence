import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';

/// Um dia da rotina na [OccurrenceStrip].
typedef OccurrenceDay = ({DateTime day, bool done});

/// Os últimos dias de uma rotina, do mais antigo ao mais recente: cheio =
/// feita, só o contorno = não feita. Sempre [slots] colunas, para os dias não
/// mudarem de lugar conforme o histórico cresce.
class OccurrenceStrip extends StatelessWidget {
  const OccurrenceStrip({required this.days, super.key});

  static const slots = 7;

  final List<OccurrenceDay> days;

  @override
  Widget build(BuildContext context) {
    final shown = days.length <= slots
        ? days
        : days.sublist(days.length - slots);
    return Row(
      children: [
        for (final d in shown) Expanded(child: _Day(d)),
        for (var i = shown.length; i < slots; i++)
          const Expanded(child: SizedBox.shrink()),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day(this.item);

  final OccurrenceDay item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final (:day, :done) = item;
    return Semantics(
      label:
          '${formatDate(day, day, lang: context.lang)}: '
          '${done ? l10n.routineStatusDone : l10n.routineStatusMissed}',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            weekdaysShortFor(context.lang)[day.weekday - 1],
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.fade,
            style: context.text.labelSmall!.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.space.xs),
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? colors.primary : null,
              border: done ? null : Border.all(color: colors.outline),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${day.day}',
                style: context.text.labelMedium!.copyWith(
                  color: done ? colors.onPrimary : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
