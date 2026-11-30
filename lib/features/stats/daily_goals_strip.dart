import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../tasks/hub/hub_stats.dart' show formatDuration;
import 'daily_goals.dart';
import 'daily_goals_providers.dart';

/// Faixa discreta com o progresso das metas diárias configuradas (foco e/ou
/// revisões). Quando nenhuma meta está ligada, ocupa espaço zero.
class DailyGoalsStrip extends ConsumerWidget {
  const DailyGoalsStrip({this.padding, super.key});

  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(todayGoalsProgressProvider);
    if (!progress.hasAny) return const SizedBox.shrink();

    final l10n = context.l10n;
    final space = context.space;
    final colors = context.colors;

    return Padding(
      padding:
          padding ??
          EdgeInsets.fromLTRB(space.page, space.sm, space.page, space.xs),
      child: Container(
        padding: EdgeInsets.all(space.md),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: context.radius.mdAll,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (progress.focus.active)
              _GoalBar(
                icon: AppIcons.pomodoro,
                label: l10n.dailyGoalFocusToday,
                valueLabel:
                    '${formatDuration(Duration(minutes: progress.focus.current))}'
                    ' / ${formatDuration(Duration(minutes: progress.focus.target))}',
                progress: progress.focus,
              ),
            if (progress.focus.active && progress.reviews.active)
              SizedBox(height: space.sm),
            if (progress.reviews.active)
              _GoalBar(
                icon: AppIcons.flashcard,
                label: l10n.dailyGoalReviewsToday,
                valueLabel:
                    '${progress.reviews.current} / ${progress.reviews.target}',
                progress: progress.reviews,
              ),
          ],
        ),
      ),
    );
  }
}

class _GoalBar extends StatelessWidget {
  const _GoalBar({
    required this.icon,
    required this.label,
    required this.valueLabel,
    required this.progress,
  });

  final IconData icon;
  final String label;
  final String valueLabel;
  final GoalProgress progress;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    final colors = context.colors;
    final success = context.palette.success.strong;
    final barColor = progress.reached ? success : colors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              progress.reached ? AppIcons.check : icon,
              size: AppIconSize.meta,
              color: progress.reached ? success : colors.onSurfaceVariant,
            ),
            SizedBox(width: space.xs),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              valueLabel,
              style: context.text.labelMedium?.tabular.copyWith(
                color: progress.reached ? success : colors.onSurface,
              ),
            ),
          ],
        ),
        SizedBox(height: space.xs),
        ClipRRect(
          borderRadius: context.radius.pillAll,
          child: LinearProgressIndicator(
            value: progress.fraction,
            minHeight: 5,
            color: barColor,
            backgroundColor: colors.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }
}
