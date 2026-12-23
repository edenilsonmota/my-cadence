import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/repositories/books_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/features/books/book_attachments.dart';
import 'package:my_cadence/features/sync/application/sync_engine.dart';
import 'package:my_cadence/features/sync/data/snapshot_repository.dart';
import 'package:my_cadence/features/sync/domain/sync_transport.dart';

import '../../data/test_db.dart';
import '../../helpers/fake_sync.dart';

/// Um "aparelho": banco próprio, o mesmo Drive falso.
class Device {
  Device(this.drive) : db = openTestDb();

  final FakeSyncTransport drive;
  final AppDatabase db;
  String? version;
  DateTime now = DateTime.now();

  TasksRepository get tasks => TasksRepository(db.tasksDao, db.tagsDao);
  SnapshotRepository get repo => SnapshotRepository(db);

  SyncEngine get engine => SyncEngine(
    repo: repo,
    transport: drive,
    loadVersion: () async => version,
    saveVersion: (v) async => version = v,
    clock: () => now,
  );

  Future<Set<String>> titles() async => {
    for (final t in await tasks.watchAllTasks().first) t.title,
  };
}

void main() {
  late FakeSyncTransport drive;
  setUp(() => drive = FakeSyncTransport());

  test(
    'primeiro sync com o Drive vazio envia tudo e limpa o pendente',
    () async {
      final a = Device(drive);
      await a.tasks.createTask(title: 'Primeira');
      final run = await a.engine.run();
      expect(run.pushed, isTrue);
      expect(drive.stored!.rows('tasks').single['title'], 'Primeira');
      expect(await a.repo.hasDirty(), isFalse);
      expect(a.version, drive.currentVersion);
    },
  );

  test('criar em A e ver em B; excluir em B some em A', () async {
    final a = Device(drive), b = Device(drive);
    final id = await a.tasks.createTask(title: 'De A');
    await a.engine.run();
    await b.engine.run();
    expect(await b.titles(), {'De A'});

    await Future<void>.delayed(const Duration(seconds: 1));
    await b.tasks.deleteTask(id);
    await b.engine.run();
    await a.engine.run();
    expect(await a.titles(), isEmpty);
  });

  test(
    'editar a mesma tarefa nos dois offline: vence a mais recente',
    () async {
      final a = Device(drive), b = Device(drive);
      final id = await a.tasks.createTask(title: 'Original');
      await a.engine.run();
      await b.engine.run();

      final ta = (await a.tasks.getTask(id))!;
      await a.tasks.saveTask(ta.copyWith(title: 'Editada em A'));
      await Future<void>.delayed(const Duration(seconds: 1));
      final tb = (await b.tasks.getTask(id))!;
      await b.tasks.saveTask(tb.copyWith(title: 'Editada em B (depois)'));

      await a.engine.run();
      await b.engine.run();
      await a.engine.run();
      expect(await a.titles(), {'Editada em B (depois)'});
      expect(await b.titles(), {'Editada em B (depois)'});
    },
  );

  test('nada mudou: não baixa nem envia', () async {
    final a = Device(drive);
    await a.tasks.createTask(title: 'X');
    await a.engine.run();
    final fetches = drive.fetches, pushes = drive.pushes;
    final run = await a.engine.run();
    expect(run.skipped, isTrue);
    expect((drive.fetches, drive.pushes), (fetches, pushes));
  });

  test('outro aparelho grava no meio: repete e não perde nada', () async {
    final a = Device(drive), b = Device(drive);
    await b.tasks.createTask(title: 'De B');
    await b.engine.run();

    await a.tasks.createTask(title: 'De A');
    var interfered = false;
    drive.afterFetch = () async {
      if (interfered) return;
      interfered = true;
      // B sincroniza algo novo entre a leitura e a gravação de A.
      await b.tasks.createTask(title: 'De B, no meio');
      drive.afterFetch = null;
      await b.engine.run();
    };
    await a.engine.run();
    expect(interfered, isTrue);
    expect(await a.titles(), {'De A', 'De B', 'De B, no meio'});
    await b.engine.run();
    expect(await b.titles(), {'De A', 'De B', 'De B, no meio'});
  });

  test('edição local durante o sync continua pendente', () async {
    final a = Device(drive);
    final id = await a.tasks.createTask(title: 'Antes');
    drive.beforePush = () async {
      drive.beforePush = null;
      await Future<void>.delayed(const Duration(seconds: 1));
      final t = (await a.tasks.getTask(id))!;
      await a.tasks.saveTask(t.copyWith(title: 'Durante'));
    };
    await a.engine.run();
    expect(await a.repo.hasDirty(), isTrue);
    await a.engine.run();
    expect(drive.stored!.rows('tasks').single['title'], 'Durante');
    expect(await a.repo.hasDirty(), isFalse);
  });

  test('sem rede: lança offline sem mexer no local', () async {
    final a = Device(drive);
    await a.tasks.createTask(title: 'X');
    drive.offlineCalls = 1;
    await expectLater(a.engine.run(), throwsA(isA<SyncOfflineException>()));
    expect(await a.repo.hasDirty(), isTrue);
    await a.engine.run();
    expect(await a.repo.hasDirty(), isFalse);
  });

  test('usar só os da nuvem substitui e registra o aparelho', () async {
    final a = Device(drive), b = Device(drive);
    await a.tasks.createTask(title: 'Na nuvem');
    await a.engine.run();
    await b.tasks.createTask(title: 'Só local');
    await b.engine.replaceWithRemote();
    expect(await b.titles(), {'Na nuvem'});
    final deviceB = await b.repo.deviceId();
    expect(drive.stored!.devices.keys, contains(deviceB));
    // E o próximo sync segue normal.
    final run = await b.engine.run();
    expect(run.skipped, isTrue);
  });

  test('sync envia imagens dos books no Drive, baixa em outro aparelho e limpa órfãos', () async {
    final dirA = Directory.systemTemp.createTempSync('sync_attach_a_');
    final dirB = Directory.systemTemp.createTempSync('sync_attach_b_');
    addTearDown(() {
      dirA.deleteSync(recursive: true);
      dirB.deleteSync(recursive: true);
    });
    final storeA = AttachmentStore(() async => dirA);
    final storeB = AttachmentStore(() async => dirB);
    final a = Device(drive), b = Device(drive);

    final imageBytes = Uint8List.fromList([10, 20, 30, 40]);
    final assetUrl = await storeA.saveBytes(imageBytes, extension: 'jpg');
    final assetName = attachmentNameFromUrl(assetUrl)!;
    // Também salva um órfão não referenciado em A.
    await storeA.writeLocal('orfao.jpg', Uint8List.fromList([9, 9]));
    (await storeA.fileFor('orfao.jpg'))
        .setLastModifiedSync(a.now.subtract(const Duration(days: 2)));
    // Inserida agora: a página ainda não foi salva.
    await storeA.writeLocal('recente.jpg', Uint8List.fromList([8, 8]));

    final booksA = BooksRepository(a.db.booksDao);
    final bookId = await booksA.createBook(title: 'Caderno');
    await booksA.createPage(
      notebookId: bookId,
      title: 'Com foto',
      content:
          '{"document":{"children":[{"type":"image","data":{"url":"$assetUrl"}}]}}',
    );

    final engineA = SyncEngine(
      repo: a.repo,
      transport: drive,
      attachments: storeA,
      attachmentTransport: drive,
      loadVersion: () async => a.version,
      saveVersion: (v) async => a.version = v,
      clock: () => a.now,
    );
    // O envio da imagem falha: o próximo ciclo tenta de novo.
    drive.failUploads = 1;
    await expectLater(engineA.run(), throwsA(isA<SyncOfflineException>()));
    final runA = await engineA.run();
    expect(runA.attachmentsUploaded, 1);
    expect(drive.attachments[assetName], imageBytes);
    // Órfão local limpo.
    expect(await storeA.hasLocal('orfao.jpg'), isFalse);
    expect(await storeA.hasLocal('recente.jpg'), isTrue);

    // Aparelho B sincroniza e recebe tanto a página quanto a imagem.
    final engineB = SyncEngine(
      repo: b.repo,
      transport: drive,
      attachments: storeB,
      attachmentTransport: drive,
      loadVersion: () async => b.version,
      saveVersion: (v) async => b.version = v,
      clock: () => b.now,
    );
    final runB = await engineB.run();
    expect(runB.attachmentsDownloaded, 1);
    expect(await storeB.readLocal(assetName), imageBytes);
  });
}
