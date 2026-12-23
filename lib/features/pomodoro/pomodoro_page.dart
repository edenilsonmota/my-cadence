import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/nav_tabs.dart';
import '../../app/shell_scope.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import '../../data/providers.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/tab_scaffold.dart';
import '../calendar/calendar_providers.dart' show focusSessionsProvider;
import '../stats/daily_goals_strip.dart';
import '../tasks/task_providers.dart';
import '../tasks/widgets/task_picker.dart';
import 'manual_time_sheet.dart';
import 'pomodoro_controller.dart';
import 'pomodoro_logic.dart';

class PomodoroPage extends ConsumerStatefulWidget {
  const PomodoroPage({this.taskId, super.key});

  /// Tarefa pré-selecionada (vindo do hub).
  final String? taskId;

  @override
  ConsumerState<PomodoroPage> createState() => _PomodoroPageState();
}

class _PomodoroPageState extends ConsumerState<PomodoroPage> {
  PomodoroKind? _kind;
  late String? _taskId = widget.taskId;

  /// O usuário já escolheu a tarefa nesta tela (então não herda a da sessão
  /// que acabou).
  bool _taskChosen = false;
  bool _screenAwake = false;

  // Guardado no início: no `dispose` o `ref` já não pode ser usado.
  late final Future<void> Function(bool on) _setScreenAwake;

  @override
  void initState() {
    super.initState();
    _setScreenAwake = ref.read(screenAwakeProvider);
  }

  @override
  void dispose() {
    if (_screenAwake) _setScreenAwake(false);
    super.dispose();
  }

  /// Mantém a tela ligada durante uma sessão rodando, se o ajuste pedir.
  void _syncScreenAwake(bool want) {
    if (!mounted || want == _screenAwake) return;
    _screenAwake = want;
    _setScreenAwake(want);
  }

  Future<void> _pickTask(
    String? current,
    ValueChanged<String?> onPicked,
  ) async {
    final picked = await pickTask(
      context,
      current: current,
      title: context.l10n.pomodoroPickTask,
    );
    if (picked != null) onPicked(picked.id);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pomodoroControllerProvider);
    final controller = ref.read(pomodoroControllerProvider.notifier);
    final settings =
        ref.watch(pomodoroSettingsProvider).value ?? const PomodoroSettings();
    final running = state.running;

    // A cada segundo: redesenha e confere se o tempo acabou (só enquanto esta
    // tela está visível: como aba ativa ou aberta por cima do shell).
    final activeTab = ShellScope.activeTabOf(context);
    final visible = activeTab == null || activeTab == NavTab.pomodoro;
    if (visible) {
      ref.listen(tickerProvider, (_, _) => controller.checkDue());
    }
    final now = visible
        ? (ref.watch(tickerProvider).value ?? ref.read(clockProvider)())
        : ref.read(clockProvider)();

    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _syncScreenAwake(
        visible && settings.keepScreenOn && running != null && !state.isPaused,
      ),
    );

    final kind = running?.kind ?? _kind ?? state.suggestedNext;
    // Parado: a tarefa escolhida, ou a do ciclo que acabou de terminar (para o
    // próximo foco continuar na mesma tarefa).
    final idleTaskId = _taskChosen || _taskId != null
        ? _taskId
        : state.finished?.taskId;
    final taskId = running != null ? running.taskId : idleTaskId;
    final duration = running == null
        ? Duration(minutes: settings.minutesFor(kind))
        : remaining(running, now);
    final ringValue = running == null ? 0.0 : progress(running, now);
    final colors = context.colors;
    final space = context.space;
    final task = taskId == null ? null : ref.watch(taskProvider(taskId)).value;
    final today = ref.watch(todayProvider);
    final focuses =
        ref
            .watch(focusSessionsProvider((from: today, to: addDays(today, 1))))
            .value ??
        const <PomodoroSession>[];
    // Posição no ciclo até a pausa longa, pelos focos completos de hoje.
    final focusNumber =
        focuses.where((s) => s.completed && !s.manual).length %
            settings.longBreakEvery +
        1;

    final l10n = context.l10n;
    return TabScaffold(
      title: l10n.navPomodoro,
      actions: [
        // Tempo feito sem cronômetro, na tarefa escolhida (ou sem tarefa).
        IconButton(
          tooltip: l10n.manualTimeLog,
          icon: const Icon(AppIcons.time),
          onPressed: () => showManualTimeSheet(context, taskId: taskId),
        ),
      ],
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          space.page,
          space.sm,
          space.page,
          space.xxl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (state.finished case final finished?)
            _FinishedCard(
              finished: finished,
              next: state.suggestedNext,
              // Com a próxima sessão já rodando (pausa iniciada sozinha),
              // "Iniciar" interromperia a que está em andamento.
              nextAlreadyRunning: running != null,
              onStartNext: () => controller.start(
                state.suggestedNext,
                taskId: finished.taskId,
              ),
              onDismiss: controller.dismissFinished,
            ),
          if (running == null)
            SegmentRow<PomodoroKind>(
              options: [
                for (final k in PomodoroKind.values) (k, k.labelFor(l10n)),
              ],
              selected: kind,
              onSelected: (k) => setState(() => _kind = k),
            )
          else
            Text(
              kind == PomodoroKind.foco
                  ? l10n.pomodoroFocusOf(focusNumber, settings.longBreakEvery)
                  : kind.labelFor(l10n),
              textAlign: TextAlign.center,
              style: context.text.bodyLarge!.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          SizedBox(height: space.sm),
          _TaskButton(
            task: task,
            onChange: () => _pickTask(
              taskId,
              (id) => running != null
                  ? controller.setTask(id)
                  : setState(() {
                      _taskId = id;
                      _taskChosen = true;
                    }),
            ),
          ),
          SizedBox(height: space.xl),
          Center(
            child: SizedBox.square(
              dimension: 280,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: 1,
                    strokeWidth: 18,
                    strokeAlign: BorderSide.strokeAlignInside,
                    color: colors.surfaceContainerHigh,
                  ),
                  CircularProgressIndicator(
                    value: ringValue,
                    strokeWidth: 18,
                    strokeAlign: BorderSide.strokeAlignInside,
                    strokeCap: StrokeCap.round,
                    color: colors.primary,
                    semanticsLabel: l10n.pomodoroCycleProgress,
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(formatClock(duration), style: context.type.timer),
                        if (running != null)
                          Text(
                            state.isPaused
                                ? l10n.pomodoroPausedSuffix
                                : l10n.pomodoroEndsAt(
                                    formatTime(endTime(running)),
                                  ),
                            style: context.text.bodyLarge!.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: space.xxl),
          _Controls(
            running: running != null,
            paused: state.isPaused,
            skipTo: kind == PomodoroKind.foco
                ? PomodoroKind.pausaCurta
                : PomodoroKind.foco,
            onStart: () => controller.start(kind, taskId: idleTaskId),
            onPause: controller.pause,
            onResume: controller.resume,
            onStop: controller.stop,
            onSkip: (next) async {
              await controller.stop();
              await controller.start(next, taskId: taskId);
            },
          ),
          SizedBox(height: space.xl),
          const DailyGoalsStrip(padding: EdgeInsets.zero),
        ],
      ),
    );
  }
}

/// Parar, pausar (ou retomar) e pular para o próximo; parado, só iniciar.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.running,
    required this.paused,
    required this.skipTo,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onStop,
    required this.onSkip,
  });

  final bool running;
  final bool paused;
  final PomodoroKind skipTo;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onStop;
  final ValueChanged<PomodoroKind> onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final shape = RoundedRectangleBorder(borderRadius: context.radius.xlAll);
    Widget main(IconData icon, String label, VoidCallback onPressed) =>
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size(148, 64),
            shape: shape,
            textStyle: context.text.titleMedium,
          ),
          icon: Icon(icon),
          label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          onPressed: onPressed,
        );
    Widget side(IconData icon, String tooltip, VoidCallback onPressed) =>
        IconButton(
          tooltip: tooltip,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            fixedSize: const Size.square(60),
            backgroundColor: colors.surfaceContainerLow,
            foregroundColor: colors.onSurface,
            shape: shape,
          ),
          onPressed: onPressed,
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (running) ...[
          side(AppIcons.stop, l10n.pomodoroStop, onStop),
          SizedBox(width: context.space.md),
        ],
        Flexible(
          child: !running
              ? main(AppIcons.play, l10n.pomodoroStart, onStart)
              : paused
              ? main(AppIcons.play, l10n.pomodoroResume, onResume)
              : main(AppIcons.pause, l10n.pomodoroPause, onPause),
        ),
        if (running) ...[
          SizedBox(width: context.space.md),
          side(
            AppIcons.skip,
            l10n.pomodoroSkipTo(skipTo.labelFor(l10n).toLowerCase()),
            () => onSkip(skipTo),
          ),
        ],
      ],
    );
  }
}

/// Tarefa do ciclo, no centro; tocar troca.
class _TaskButton extends StatelessWidget {
  const _TaskButton({required this.task, required this.onChange});

  final Task? task;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Tooltip(
      message: l10n.pomodoroPickTask,
      child: InkWell(
        borderRadius: context.radius.lgAll,
        onTap: onChange,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.space.md,
            vertical: context.space.sm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  task?.title ?? l10n.pomodoroNoTask,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.text.headlineMedium,
                ),
              ),
              SizedBox(width: context.space.xs),
              Icon(
                AppIcons.dropdown,
                size: AppIconSize.standard,
                color: context.colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinishedCard extends ConsumerWidget {
  const _FinishedCard({
    required this.finished,
    required this.next,
    required this.nextAlreadyRunning,
    required this.onStartNext,
    required this.onDismiss,
  });

  final PomodoroSession finished;
  final PomodoroKind next;
  final bool nextAlreadyRunning;
  final VoidCallback onStartNext;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final focus = finished.kind == PomodoroKind.foco;
    final task = finished.taskId == null
        ? null
        : ref.watch(taskProvider(finished.taskId!)).value;
    final canComplete =
        focus && task != null && task.status != TaskStatus.feita;
    final colors = Theme.of(context).colorScheme;
    final nextLabel = next.labelFor(l10n);

    return Card.filled(
      color: colors.secondaryContainer,
      margin: EdgeInsets.only(bottom: context.space.lg),
      child: Padding(
        padding: EdgeInsets.all(context.space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              focus
                  ? l10n.pomodoroFocusDone
                  : l10n.pomodoroBreakDone(finished.kind.labelFor(l10n)),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            SizedBox(height: context.space.xs),
            Text(
              nextAlreadyRunning
                  ? l10n.pomodoroNextRunning(nextLabel)
                  : l10n.pomodoroNextLabel(nextLabel),
            ),
            SizedBox(height: context.space.md),
            Wrap(
              spacing: context.space.sm,
              runSpacing: context.space.xs,
              children: [
                if (!nextAlreadyRunning)
                  FilledButton(
                    onPressed: onStartNext,
                    child: Text(
                      l10n.pomodoroStartNext(nextLabel.toLowerCase()),
                    ),
                  ),
                if (canComplete)
                  OutlinedButton(
                    onPressed: () async {
                      await ref
                          .read(tasksRepositoryProvider)
                          .completeTask(task.id);
                    },
                    child: Text(l10n.pomodoroCompleteTask(task.title)),
                  ),
                TextButton(
                  onPressed: onDismiss,
                  child: Text(l10n.actionDismiss),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
