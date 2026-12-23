import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/core/notifications.dart';
import 'package:my_cadence/desktop/desktop_scheduler.dart';

void main() {
  final start = DateTime(2026, 11, 23, 9);

  AlarmSpec alarm(int id, Duration after, {AlarmKind kind = AlarmKind.task}) =>
      AlarmSpec(
        id: id,
        time: start.add(after),
        title: 'T$id',
        body: '',
        payload: '$id',
        kind: kind,
      );

  late DateTime now;
  late List<int> shown;
  late DesktopScheduler scheduler;

  setUp(() {
    now = start;
    shown = [];
    scheduler = DesktopScheduler(
      show: (a) async => shown.add(a.id),
      clock: () => now,
    );
  });

  testWidgets('avisa na hora, cancela e ignora o passado', (tester) async {
    await scheduler.schedule(alarm(1, const Duration(seconds: 5)));
    await scheduler.schedule(alarm(2, const Duration(seconds: 8)));
    await scheduler.schedule(alarm(3, const Duration(seconds: -5)));
    await scheduler.cancel(2);
    expect(await scheduler.pendingIds(), {1});
    now = start.add(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(shown, [1]);
    expect(await scheduler.pendingIds(), isEmpty);
    scheduler.dispose();
  });

  testWidgets('computador dormiu: avisa logo ao acordar', (tester) async {
    await scheduler.schedule(alarm(1, const Duration(hours: 1)));
    // O relógio andou duas horas, mas os timers ficaram parados.
    now = start.add(const Duration(hours: 2));
    await tester.pump(scheduler.checkEvery);
    expect(shown, [1]);
    scheduler.dispose();
  });

  testWidgets('lembretes desligados: só o Pomodoro avisa', (tester) async {
    scheduler.taskReminders = false;
    await scheduler.schedule(alarm(1, const Duration(seconds: 1)));
    await scheduler.schedule(
      alarm(2, const Duration(seconds: 1), kind: AlarmKind.pomodoro),
    );
    now = start.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(shown, [2]);
    scheduler.dispose();
  });
}
