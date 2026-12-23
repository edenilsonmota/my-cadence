/// O que o ícone na barra do sistema mostra. Puro, sem Flutter nem plugin.
library;

import '../../app/l10n/l10n.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import '../../features/pomodoro/pomodoro_controller.dart';
import '../../features/pomodoro/pomodoro_logic.dart';

enum TrayCommand {
  open,
  openPomodoro,
  startFocus,
  startNext,
  pause,
  resume,
  stop,
  openTask,
  newTask,
  quit,
}

class TrayEntry {
  const TrayEntry(this.label, [this.command, this.taskId]);

  static const separator = TrayEntry('');

  final String label;

  /// `null`: só informa (ou é a linha que separa).
  final TrayCommand? command;
  final String? taskId;

  bool get isSeparator => label.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is TrayEntry &&
      other.label == label &&
      other.command == command &&
      other.taskId == taskId;

  @override
  int get hashCode => Object.hash(label, command, taskId);
}

enum TrayFace { idle, focus, rest, paused, finished }

/// O desenho do ícone. Em andamento, os minutos que faltam e um anel.
typedef TrayIcon = ({TrayFace face, int? minutes, int step});

/// Em quantos passos o anel anda (cada um é um desenho novo).
const trayRingSteps = 24;

class TrayModel {
  const TrayModel({
    required this.icon,
    required this.title,
    required this.entries,
  });

  final TrayIcon icon;

  /// Texto ao lado do ícone, onde a barra mostra (Ubuntu): "24:13".
  final String title;
  final List<TrayEntry> entries;
}

/// Quantas tarefas cabem no menu.
const trayMaxTasks = 5;

/// As tarefas do menu: as que estão em "fazendo", depois as atrasadas e as de
/// hoje, só as abertas.
List<Task> trayTasks(List<Task> overdue, List<Task> today) {
  final open = {
    for (final t in [...overdue, ...today])
      if (t.status == TaskStatus.aFazer || t.status == TaskStatus.fazendo)
        t.id: t,
  }.values;
  return [
    ...open.where((t) => t.status == TaskStatus.fazendo),
    ...open.where((t) => t.status != TaskStatus.fazendo),
  ];
}

TrayModel buildTrayModel({
  required PomodoroState pomodoro,
  required DateTime now,
  required List<Task> tasks,
  required AppLocalizations l10n,
  String? focusTitle,
}) {
  final running = pomodoro.running;
  final finished = pomodoro.finished;
  final entries = <TrayEntry>[];
  final TrayIcon icon;
  var title = '';

  if (running != null) {
    final left = remaining(running, now);
    final minutes = (left.inSeconds / 60).ceil();
    final kind = running.kind.labelFor(l10n);
    title = formatClock(left);
    icon = (
      face: pomodoro.isPaused
          ? TrayFace.paused
          : running.kind == PomodoroKind.foco
          ? TrayFace.focus
          : TrayFace.rest,
      minutes: minutes,
      step: (progress(running, now) * trayRingSteps).floor(),
    );
    entries.addAll([
      TrayEntry(
        pomodoro.isPaused
            ? '$kind · ${l10n.pomodoroPausedSuffix}'
            : l10n.trayRunning(kind, minutes),
        TrayCommand.openPomodoro,
      ),
      if (focusTitle != null && running.taskId != null)
        TrayEntry(_short(focusTitle), TrayCommand.openTask, running.taskId),
      if (pomodoro.isPaused)
        TrayEntry(l10n.pomodoroResume, TrayCommand.resume)
      else
        TrayEntry(l10n.pomodoroPause, TrayCommand.pause),
      TrayEntry(l10n.pomodoroStop, TrayCommand.stop),
    ]);
  } else {
    icon = (
      face: finished == null ? TrayFace.idle : TrayFace.finished,
      minutes: null,
      step: 0,
    );
    final next = pomodoro.suggestedNext;
    if (finished != null && next != PomodoroKind.foco) {
      entries.add(
        TrayEntry(
          l10n.trayStart(next.labelFor(l10n).toLowerCase()),
          TrayCommand.startNext,
        ),
      );
    }
    entries.add(
      TrayEntry(
        l10n.trayStart(l10n.pomodoroFocus.toLowerCase()),
        TrayCommand.startFocus,
      ),
    );
  }

  entries.add(TrayEntry.separator);
  if (tasks.isEmpty) {
    entries.add(TrayEntry(l10n.trayNoTasks));
  } else {
    entries.add(TrayEntry(l10n.trayTasks(tasks.length)));
    for (final task in tasks.take(trayMaxTasks)) {
      final at = task.startAt ?? task.dueAt;
      entries.add(
        TrayEntry(
          task.hasTime && at != null
              ? '${formatTime(at)}  ${_short(task.title)}'
              : _short(task.title),
          TrayCommand.openTask,
          task.id,
        ),
      );
    }
  }
  entries.addAll([
    TrayEntry(l10n.tasksNew, TrayCommand.newTask),
    TrayEntry.separator,
    TrayEntry(l10n.desktopOpen, TrayCommand.open),
    TrayEntry(l10n.desktopQuit, TrayCommand.quit),
  ]);
  return TrayModel(icon: icon, title: title, entries: entries);
}

String _short(String text) =>
    text.length <= 40 ? text : '${text.substring(0, 39).trimRight()}…';
