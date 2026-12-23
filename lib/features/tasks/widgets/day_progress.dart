import 'package:flutter/material.dart';

import '../../../app/l10n/l10n.dart';
import '../../../app/theme/app_theme.dart';

/// Um traço por tarefa do dia, cheio quando feita, e a contagem.
class DayProgress extends StatelessWidget {
  const DayProgress({required this.done, required this.total, super.key});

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
