import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/app/l10n/l10n.dart';
import 'package:my_cadence/app/theme/app_theme.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/pomodoro_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/desktop/tray/tray_icon.dart';
import 'package:my_cadence/desktop/tray/tray_model.dart';
import 'package:my_cadence/features/pomodoro/pomodoro_controller.dart';

import '../data/test_db.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('pt'));
  final start = DateTime(2026, 11, 23, 9);
  late AppDatabase db;
  late TasksRepository tasks;

  setUp(() {
    db = openTestDb();
    tasks = TasksRepository(db.tasksDao, db.tagsDao);
  });

  Future<PomodoroSession> focus({String? taskId}) async {
    final repo = PomodoroRepository(db.pomodoroDao);
    await repo.startSession(
      kind: PomodoroKind.foco,
      plannedMinutes: 25,
      startedAt: start,
      taskId: taskId,
    );
    return (await repo.getRunning())!;
  }

  TrayModel model(
    PomodoroState pomodoro, {
    Duration after = Duration.zero,
    List<Task> tasks = const [],
    String? focusTitle,
  }) => buildTrayModel(
    pomodoro: pomodoro,
    now: start.add(after),
    tasks: tasks,
    l10n: l10n,
    focusTitle: focusTitle,
  );

  List<String> labels(TrayModel m) => [for (final e in m.entries) e.label];

  test('parado: iniciar foco e nada para hoje', () {
    final m = model(const PomodoroState());
    expect(m.icon.face, TrayFace.idle);
    expect(m.title, '');
    expect(m.entries.first.command, TrayCommand.startFocus);
    expect(labels(m), contains('Nada em aberto para hoje'));
    expect(m.entries.last.command, TrayCommand.quit);
  });

  test('em foco: tempo, tarefa e pausar', () async {
    final id = await tasks.createTask(title: 'Relatório');
    final session = await focus(taskId: id);
    final m = model(
      PomodoroState(running: session),
      after: const Duration(minutes: 5, seconds: 30),
      focusTitle: 'Relatório',
    );
    expect(m.title, '19:30');
    expect((m.icon.face, m.icon.minutes), (TrayFace.focus, 20));
    expect(labels(m).take(4), [
      'Foco · faltam 20 min',
      'Relatório',
      'Pausar',
      'Parar',
    ]);
  });

  test('o menu só muda quando muda o minuto (não fecha sozinho)', () async {
    final state = PomodoroState(running: await focus());
    final a = model(state, after: const Duration(seconds: 70));
    final b = model(state, after: const Duration(seconds: 110));
    expect(a.title, isNot(b.title));
    expect(a.entries, b.entries);
    expect(a.icon.minutes, b.icon.minutes);
  });

  test('pausado: retomar no lugar de pausar', () async {
    final session = await focus();
    final m = model(
      PomodoroState(
        running: session.copyWith(
          pausedAt: Value(start.add(const Duration(minutes: 5))),
        ),
      ),
      after: const Duration(hours: 1),
    );
    expect(m.icon.face, TrayFace.paused);
    expect(m.title, '20:00');
    expect(labels(m), contains('Retomar'));
    expect(labels(m), isNot(contains('Pausar')));
  });

  test('terminou: oferece a pausa e um novo foco', () async {
    final m = model(
      PomodoroState(
        finished: await focus(),
        suggestedNext: PomodoroKind.pausaCurta,
      ),
    );
    expect(m.icon.face, TrayFace.finished);
    expect(labels(m).take(2), ['Iniciar pausa curta', 'Iniciar foco']);
  });

  test('tarefas: fazendo primeiro, sem as feitas, no máximo cinco', () async {
    for (var i = 0; i < 7; i++) {
      await tasks.createTask(
        title: 'T$i',
        dueAt: DateTime(2026, 11, 23, 8 + i),
        hasTime: true,
      );
    }
    var all = await tasks.watchAllTasks().first;
    Task named(String t) => all.firstWhere((x) => x.title == t);
    await tasks.setStatus(named('T0').id, TaskStatus.feita, now: start);
    await tasks.setStatus(named('T4').id, TaskStatus.fazendo, now: start);
    all = await tasks.watchAllTasks().first
      ..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));
    final open = trayTasks(const [], all);
    expect(open, hasLength(6));
    final m = model(const PomodoroState(), tasks: open);
    expect(labels(m), contains('6 tarefas abertas hoje'));
    final shown = m.entries.where((e) => e.command == TrayCommand.openTask);
    expect(shown, hasLength(trayMaxTasks));
    expect(shown.first.label, '12:00  T4');
  });

  testWidgets('desenha o ícone e não acumula arquivos', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('icone');
      addTearDown(() => dir.delete(recursive: true));
      final painter = TrayIconPainter(dir);
      final colors = buildTheme(Brightness.dark).colorScheme;
      final paths = <String>{};
      for (var i = 0; i < 8; i++) {
        final path = await painter.draw((
          face: TrayFace.focus,
          minutes: 25 - i,
          step: i,
        ), colors);
        paths.add(path);
        expect((await File(path).readAsBytes()).take(4), [
          0x89, 0x50, 0x4E, 0x47, //
        ]);
      }
      expect(paths, hasLength(8));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(dir.listSync().length, lessThanOrEqualTo(4));
    });
  });

  test('ícone do Windows leva o PNG dentro', () {
    final ico = pngToIco(Uint8List.fromList([1, 2, 3]));
    expect(ico.take(6), [0, 0, 1, 0, 1, 0]);
    expect(ico.sublist(22), [1, 2, 3]);
    expect(ico[14], 3);
    expect(ico[18], 22);
  });
}
