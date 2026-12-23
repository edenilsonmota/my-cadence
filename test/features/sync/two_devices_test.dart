import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/pomodoro_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/features/sync/application/sync_engine.dart';
import 'package:my_cadence/features/sync/data/snapshot_repository.dart';
import 'package:my_cadence/features/sync/domain/merge.dart';
import 'package:my_cadence/features/sync/domain/snapshot.dart';

import '../../data/test_db.dart';
import '../../helpers/fake_sync.dart';

/// Celular e computador com a mesma conta: nada do que a pessoa fez pode
/// sumir.
class Device {
  Device(this.drive, {this.sends = true}) : db = openTestDb();

  final FakeSyncTransport drive;
  final AppDatabase db;
  bool sends;
  String? version;
  final copies = <({Snapshot snapshot, MergeCounts counts, bool first})>[];

  TasksRepository get tasks => TasksRepository(db.tasksDao, db.tagsDao);
  PomodoroRepository get pomodoro => PomodoroRepository(db.pomodoroDao);
  SnapshotRepository get repo => SnapshotRepository(db);

  Future<SyncRun> sync() => SyncEngine(
    repo: repo,
    transport: drive,
    loadVersion: () async => version,
    saveVersion: (v) async => version = v,
    clock: DateTime.now,
    canSend: () async => sends,
    beforeApply: (local, counts, {required first}) async =>
        copies.add((snapshot: local, counts: counts, first: first)),
  ).run();

  Future<Set<String>> titles() async => {
    for (final t in await tasks.watchAllTasks().first) t.title,
  };

  /// Finge que tudo foi gravado há uma hora (o banco guarda segundos).
  Future<void> age() async {
    for (final table in ['tasks', 'pomodoro_sessions']) {
      await db.customStatement(
        'UPDATE $table SET updated_at = updated_at - 3600',
      );
    }
  }
}

void main() {
  late FakeSyncTransport drive;
  late Device phone, pc;

  setUp(() {
    drive = FakeSyncTransport();
    phone = Device(drive);
    pc = Device(drive, sends: false);
  });

  group('computador só recebendo', () {
    test('recebe tudo e não grava nada na nuvem', () async {
      await phone.tasks.createTask(title: 'Do celular');
      await phone.sync();
      final cloud = drive.stored!.encode();

      await pc.tasks.createTask(title: 'Do computador');
      final run = await pc.sync();
      expect(run.pushed, isFalse);
      expect(await pc.titles(), {'Do celular', 'Do computador'});
      expect(drive.stored!.encode(), cloud);
      expect(drive.pushes, 1);
      // Continua pendente, esperando a pessoa ligar o envio.
      expect(await pc.repo.hasDirty(), isTrue);
      expect((await pc.sync()).skipped, isTrue);
    });

    test('apagar tudo no computador não apaga no celular', () async {
      final id = await phone.tasks.createTask(title: 'Importante');
      await phone.sync();
      await pc.sync();
      await pc.tasks.deleteTask(id);
      await pc.sync();
      await phone.sync();
      expect(await phone.titles(), {'Importante'});
    });

    test('nuvem vazia: continua vazia', () async {
      await pc.tasks.createTask(title: 'X');
      expect((await pc.sync()).skipped, isTrue);
      expect(drive.stored, isNull);
      expect(await pc.titles(), {'X'});
    });

    test('ao ligar o envio, o que estava pendente sobe', () async {
      await phone.tasks.createTask(title: 'Do celular');
      await phone.sync();
      await pc.tasks.createTask(title: 'Do computador');
      await pc.sync();
      pc.sends = true;
      expect((await pc.sync()).pushed, isTrue);
      await phone.sync();
      expect(await phone.titles(), {'Do celular', 'Do computador'});
    });
  });

  test('computador vazio nunca esvazia o celular', () async {
    for (var i = 0; i < 20; i++) {
      await phone.tasks.createTask(title: 'T$i');
    }
    await phone.sync();
    pc.sends = true;
    await pc.sync();
    await phone.sync();
    expect(await phone.titles(), hasLength(20));
    expect(phone.copies, isEmpty);
  });

  test('avisa antes de aplicar, com quantas linhas somem daqui', () async {
    final ids = [
      for (var i = 0; i < 6; i++) await phone.tasks.createTask(title: 'T$i'),
    ];
    await phone.age();
    await phone.sync();
    pc.sends = true;
    await pc.sync();
    for (final id in ids) {
      await pc.tasks.deleteTask(id);
    }
    await pc.sync();
    await phone.sync();
    expect(phone.copies.single.counts.removedHere, 6);
    expect(phone.copies.single.snapshot.rows('tasks'), hasLength(6));
    expect(phone.copies.single.first, isFalse);
  });

  group('virada automática', () {
    final yesterday = DateTime(2026, 11, 22, 9);
    final today = DateTime(2026, 11, 23);

    Future<String> routineOnBoth() async {
      final id = await phone.tasks.createTask(
        title: 'Inglês',
        dueAt: yesterday,
        hasTime: true,
        recurrenceRule: 'FREQ=DAILY',
      );
      await phone.age();
      await phone.sync();
      pc.sends = true;
      await pc.sync();
      return id;
    }

    test('rotina feita no celular vence a falta deduzida no '
        'computador', () async {
      final id = await routineOnBoth();
      await phone.tasks.completeTask(id, now: DateTime(2026, 11, 22, 22));
      // O computador vira o dia sem saber da conclusão, e envia primeiro.
      expect(await pc.tasks.rolloverMissedRoutines(today), 1);
      await pc.sync();
      await phone.sync();
      await pc.sync();
      for (final device in [phone, pc]) {
        final history = await device.tasks.watchCompletions(id).first;
        expect(history.single.status, OccurrenceStatus.concluida);
        expect(
          (await device.tasks.getTask(id))!.dueAt,
          DateTime(2026, 11, 23, 9),
        );
      }
    });

    test('edição ainda não recebida vence a virada', () async {
      final id = await routineOnBoth();
      final task = (await phone.tasks.getTask(id))!;
      await phone.tasks.saveTask(task.copyWith(title: 'Inglês avançado'));
      await pc.tasks.rolloverMissedRoutines(today);
      await pc.sync();
      await phone.sync();
      await pc.sync();
      expect(await phone.titles(), {'Inglês avançado'});
      expect(await pc.titles(), {'Inglês avançado'});
    });

    test('os dois viram o dia sozinhos: uma falta só', () async {
      final id = await routineOnBoth();
      await pc.tasks.rolloverMissedRoutines(today);
      await phone.tasks.rolloverMissedRoutines(today);
      await pc.sync();
      await phone.sync();
      await pc.sync();
      for (final device in [phone, pc]) {
        expect(await device.tasks.watchCompletions(id).first, hasLength(1));
      }
    });
  });

  test('pausa no celular vence o fim deduzido no computador', () async {
    final start = DateTime(2026, 11, 23, 9);
    final id = await phone.pomodoro.startSession(
      kind: PomodoroKind.foco,
      plannedMinutes: 25,
      startedAt: start,
    );
    await phone.age();
    await phone.sync();
    pc.sends = true;
    await pc.sync();
    await phone.pomodoro.pauseSession(
      id,
      at: start.add(const Duration(minutes: 10)),
    );
    await pc.pomodoro.finishSession(
      id,
      endedAt: start.add(const Duration(minutes: 25)),
      completed: true,
      automatic: true,
    );
    await pc.sync();
    await phone.sync();
    await pc.sync();
    for (final device in [phone, pc]) {
      expect((await device.pomodoro.getRunning())?.pausedAt, isNotNull);
    }
  });

  test('desfazer e refazer a conclusão mantém uma linha só', () async {
    final id = await phone.tasks.createTask(
      title: 'Inglês',
      dueAt: DateTime(2026, 11, 22, 9),
      recurrenceRule: 'FREQ=DAILY',
    );
    final at = DateTime(2026, 11, 22, 9);
    final completion = await phone.tasks.addCompletion(id, at);
    await phone.tasks.deleteCompletion(completion);
    expect(await phone.tasks.watchCompletions(id).first, isEmpty);
    await phone.tasks.addCompletion(id, at);
    expect(await phone.tasks.watchCompletions(id).first, hasLength(1));
  });
}
