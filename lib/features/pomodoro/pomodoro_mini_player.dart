import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/nav_tabs.dart';
import '../../app/nav_tabs_providers.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/enums.dart';
import '../tasks/task_providers.dart';
import 'pomodoro_controller.dart';
import 'pomodoro_logic.dart';

/// Faixa acima das abas enquanto há sessão (ou uma recém-concluída). O toque
/// abre a tela do pomodoro.
class PomodoroMiniPlayer extends ConsumerWidget {
  const PomodoroMiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pomodoroControllerProvider);
    final controller = ref.read(pomodoroControllerProvider.notifier);
    final running = state.running;
    final finished = state.finished;
    if (running == null && finished == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final colors = context.colors;
    void open() =>
        openNavTab(context, ref.read(navTabsProvider), NavTab.pomodoro);

    if (running == null) {
      return _Strip(
        onTap: open,
        title: finished!.kind == PomodoroKind.foco
            ? l10n.pomodoroFocusDoneShort
            : l10n.pomodoroBreakDone(finished.kind.labelFor(l10n)),
        subtitle: l10n.pomodoroNextLabel(state.suggestedNext.labelFor(l10n)),
        action: IconButton(
          tooltip: l10n.actionDismiss,
          icon: const Icon(AppIcons.close),
          onPressed: controller.dismissFinished,
        ),
      );
    }

    // Só bate o relógio enquanto corre (pausado, o tempo está parado).
    if (!state.isPaused) {
      ref.listen(tickerProvider, (_, _) => controller.checkDue());
    }
    final now = state.isPaused
        ? ref.read(clockProvider)()
        : ref.watch(tickerProvider).value ?? ref.read(clockProvider)();
    final task = running.taskId == null
        ? null
        : ref.watch(taskProvider(running.taskId!)).value;
    final kind = running.kind.labelFor(l10n);

    return _Strip(
      onTap: open,
      title: task?.title ?? kind,
      subtitle: state.isPaused ? '$kind · ${l10n.pomodoroPausedSuffix}' : kind,
      time: formatClock(remaining(running, now)),
      action: IconButton(
        tooltip: state.isPaused ? l10n.pomodoroResume : l10n.pomodoroPause,
        icon: Icon(state.isPaused ? AppIcons.play : AppIcons.pause),
        style: IconButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: context.radius.mdAll),
        ),
        onPressed: state.isPaused ? controller.resume : controller.pause,
      ),
    );
  }
}

class _Strip extends StatelessWidget {
  const _Strip({
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
    this.time,
  });

  final String title;
  final String subtitle;
  final String? time;
  final Widget action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    return Material(
      color: context.surfaces.tint,
      child: Padding(
        padding: EdgeInsets.fromLTRB(space.sm, space.sm, space.sm, 0),
        child: Material(
          color: context.colors.surfaceContainerHigh,
          borderRadius: context.radius.lgAll,
          child: InkWell(
            borderRadius: context.radius.lgAll,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                space.lg,
                space.sm,
                space.sm,
                space.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleSmall,
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall!.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (time != null) ...[
                    SizedBox(width: space.md),
                    Text(time!, style: context.text.titleLarge!.tabular),
                    SizedBox(width: space.md),
                  ],
                  action,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
