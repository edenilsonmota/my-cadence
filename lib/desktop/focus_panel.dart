import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/clock.dart';
import '../app/l10n/l10n.dart';
import '../app/nav_tabs.dart';
import '../app/theme/app_theme.dart';
import '../features/pomodoro/pomodoro_controller.dart';
import '../features/pomodoro/pomodoro_logic.dart';
import '../features/tasks/task_providers.dart';

/// O foco em andamento, no pé do menu lateral.
class FocusPanel extends ConsumerWidget {
  const FocusPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pomodoroControllerProvider);
    final running = state.running;
    if (running == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final space = context.space;
    final controller = ref.read(pomodoroControllerProvider.notifier);
    final now = state.isPaused
        ? ref.read(clockProvider)()
        : ref.watch(tickerProvider).value ?? ref.read(clockProvider)();
    final task = running.taskId == null
        ? null
        : ref.watch(taskProvider(running.taskId!)).value;
    final kind = running.kind.labelFor(l10n);

    return Padding(
      padding: EdgeInsets.all(space.md),
      child: Material(
        color: context.colors.surfaceContainerHigh,
        borderRadius: context.radius.lgAll,
        child: InkWell(
          borderRadius: context.radius.lgAll,
          onTap: () => context.go(NavTab.pomodoro.tabRoute),
          child: Padding(
            padding: EdgeInsets.all(space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task?.title ?? kind,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatClock(remaining(running, now)),
                        style: context.type.metric,
                      ),
                    ),
                    IconButton(
                      tooltip: state.isPaused
                          ? l10n.pomodoroResume
                          : l10n.pomodoroPause,
                      icon: Icon(
                        state.isPaused ? AppIcons.play : AppIcons.pause,
                      ),
                      onPressed: state.isPaused
                          ? controller.resume
                          : controller.pause,
                    ),
                    IconButton(
                      tooltip: l10n.pomodoroStop,
                      icon: const Icon(AppIcons.stop),
                      onPressed: controller.stop,
                    ),
                  ],
                ),
                LinearProgressIndicator(
                  value: progress(running, now),
                  borderRadius: context.radius.pillAll,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
