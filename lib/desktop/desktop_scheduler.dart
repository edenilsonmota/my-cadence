import 'dart:async';

import '../core/notifications.dart';
import '../features/tasks/alarm_diagnostics.dart';

/// Lembretes no computador: o Linux não agenda avisos para depois, então o
/// próprio app espera a hora. Só avisa com o Cadence aberto (a janela pode
/// estar fechada, com o ícone na barra).
class DesktopScheduler implements AlarmScheduler {
  DesktopScheduler({
    required this.show,
    this.hide,
    DateTime Function()? clock,
    this.checkEvery = const Duration(seconds: 15),
  }) : _clock = clock ?? DateTime.now;

  final Future<void> Function(AlarmSpec alarm) show;
  final Future<void> Function(int id)? hide;
  final DateTime Function() _clock;

  /// Conferência pelo relógio de parede: os timers param enquanto o
  /// computador dorme e, sozinhos, avisariam atrasado ao acordar.
  final Duration checkEvery;

  /// "Lembretes de tarefas neste computador" (o Pomodoro avisa sempre).
  bool taskReminders = true;

  final Map<int, AlarmSpec> _waiting = {};
  Timer? _next;
  Timer? _check;

  @override
  Future<void> schedule(AlarmSpec alarm) async {
    if (!alarm.time.isAfter(_clock())) return;
    _waiting[alarm.id] = alarm;
    _arm();
  }

  @override
  Future<void> cancel(int id) async {
    _waiting.remove(id);
    _arm();
    await hide?.call(id);
  }

  @override
  Future<Set<int>> pendingIds() async => _waiting.keys.toSet();

  void _arm() {
    _next?.cancel();
    if (_waiting.isEmpty) {
      _check?.cancel();
      _check = null;
      return;
    }
    _check ??= Timer.periodic(checkEvery, (_) => fireDue());
    final first = _waiting.values
        .map((a) => a.time)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final wait = first.difference(_clock());
    _next = Timer(wait.isNegative ? Duration.zero : wait, fireDue);
  }

  /// Mostra tudo o que já passou da hora.
  void fireDue() {
    final now = _clock();
    final due = _waiting.values.where((a) => !a.time.isAfter(now)).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    for (final alarm in due) {
      _waiting.remove(alarm.id);
      if (alarm.kind == AlarmKind.pomodoro || taskReminders) {
        // Sem servidor de notificações, o app segue sem o aviso.
        unawaited(show(alarm).catchError((Object _) {}));
      }
    }
    _arm();
  }

  void dispose() {
    _next?.cancel();
    _check?.cancel();
    _waiting.clear();
  }

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> canUseFullScreenIntent() async => true;

  @override
  Future<bool> requestFullScreenIntentPermission() async => true;

  @override
  Future<AlarmDiagnostics> getDiagnostics() async => AlarmDiagnostics.allGood;

  @override
  Future<void> openDiagnosticSettings(AlarmDiagnosticAction action) async {}
}
