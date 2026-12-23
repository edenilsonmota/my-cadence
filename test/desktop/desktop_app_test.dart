import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/app/nav_tabs.dart';
import 'package:my_cadence/app/nav_tabs_providers.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/repositories/settings_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/desktop/desktop_platform.dart';
import 'package:my_cadence/features/sync/application/account_controller.dart';
import 'package:my_cadence/features/sync/data/google_account.dart';
import 'package:my_cadence/features/sync/data/snapshot_repository.dart';
import 'package:my_cadence/features/tasks/task_sheet.dart';

import '../data/test_db.dart';
import '../helpers/fake_sync.dart';
import '../helpers/pump_app.dart';

const _me = AccountInfo(id: '1', email: 'eu@exemplo.com', name: 'Eu Mesmo');

class _WaitingAccount extends FakeAccountApi {
  _WaitingAccount() : super(configured: true, usesBrowser: true);

  @override
  Future<AccountInfo> signIn() {
    signIns++;
    return Completer<AccountInfo>().future;
  }
}

Future<AppDatabase> pumpDesktop(
  WidgetTester tester, {
  Future<void> Function(AppDatabase db)? seed,
  GoogleAccountApi? accountApi,
  FakeSyncTransport? drive,
  Size size = const Size(1180, 780),
}) {
  return pumpApp(
    tester,
    seed: seed,
    size: size,
    platform: const DesktopPlatform(),
    accountApi: accountApi,
    syncTransport: drive,
    overrides: [navTabsProvider.overrideWithValue(NavTab.values)],
  );
}

Future<void> shortcut(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await settle(tester);
}

void main() {
  testWidgets('menu fixo abre todas as telas, sem login', (tester) async {
    await pumpDesktop(tester);
    for (final label in [
      'Tarefas',
      'Agenda',
      'Pomodoro',
      'Métricas',
      'Buscar',
      'Tags',
      'Lixeira',
      'Ajustes',
      'Hoje',
    ]) {
      await tester.tap(find.text(label).first);
      await settle(tester);
      expect(tester.takeException(), isNull, reason: label);
      expect(find.text('Nova tarefa'), findsWidgets, reason: label);
    }
  });

  testWidgets('cabe na menor janela', (tester) async {
    await pumpDesktop(tester, size: const Size(760, 520));
    for (final label in ['Tarefas', 'Agenda', 'Pomodoro', 'Métricas']) {
      await tester.tap(find.text(label).first);
      await settle(tester);
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('atalhos: trocar de tela e nova tarefa', (tester) async {
    await pumpDesktop(tester);
    await shortcut(tester, LogicalKeyboardKey.digit3);
    expect(find.byTooltip('Buscar'), findsWidgets);
    await shortcut(tester, LogicalKeyboardKey.digit1);
    await shortcut(tester, LogicalKeyboardKey.keyN);
    expect(find.byType(TaskSheet), findsOneWidget);
  });

  testWidgets('Ajustes: seção do computador, nada de alarme do '
      'celular', (tester) async {
    final db = await pumpDesktop(tester);
    await shortcut(tester, LogicalKeyboardKey.comma);
    expect(find.text('Barra de navegação'), findsNothing);
    final keep = find.text('Continuar na barra ao fechar');
    await tester.scrollUntilVisible(
      keep,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(keep);
    await settle(tester);
    final saved = await tester.runAsync(
      () =>
          SettingsRepository(db.settingsDao)
              .getString('device.desktopKeepInTray'),
    );
    expect(saved, 'false');
  });

  testWidgets('começa só recebendo; o envio é ligado na conta', (tester) async {
    final drive = FakeSyncTransport();
    await tester.runAsync(() async {
      final phone = openTestDb();
      await TasksRepository(
        phone.tasksDao,
        phone.tagsDao,
      ).createTask(title: 'Do celular', dueAt: DateTime(2026, 11, 23));
      drive.store(
        await SnapshotRepository(phone).readLocal(now: DateTime.now()),
      );
    });
    await pumpDesktop(
      tester,
      drive: drive,
      accountApi: FakeAccountApi(configured: true, account: _me),
      seed: (db) async {
        await SettingsRepository(db.settingsDao)
            .setString(SyncKeys.account, _me.toJson());
        await TasksRepository(
          db.tasksDao,
          db.tagsDao,
        ).createTask(title: 'Daqui', dueAt: DateTime(2026, 11, 23));
      },
    );
    // A cópia de segurança e a mesclagem usam disco e banco de verdade.
    for (var i = 0; i < 5; i++) {
      await settle(tester);
    }
    expect(find.text('Do celular'), findsWidgets);
    expect(drive.pushes, 0);
    expect(find.textContaining('só recebendo'), findsOneWidget);

    await tester.tap(find.text('Eu Mesmo'));
    await settle(tester);
    await tester.tap(find.text('Enviar alterações deste computador'));
    await settleSync(tester);
    expect(drive.pushes, 1);
    expect(drive.stored!.rows('tasks'), hasLength(2));
  });

  testWidgets('login no navegador: explica a espera e deixa '
      'reabrir', (tester) async {
    final api = _WaitingAccount();
    await pumpDesktop(tester, accountApi: api);
    await tester.tap(find.text('Conectar conta'));
    await settle(tester);
    await tester.tap(find.text('Conectar com Google'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Termine o login no navegador'), findsOneWidget);
    await tester.tap(find.text('Abrir o navegador de novo'));
    await tester.pump(const Duration(seconds: 1));
    expect(api.signIns, 2);
  });
}
