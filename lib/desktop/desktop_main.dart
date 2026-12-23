import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/bootstrap.dart';
import '../app/l10n/l10n.dart';
import '../app/nav_tabs.dart';
import '../app/nav_tabs_providers.dart';
import '../app/notification_navigation.dart';
import '../app/router.dart';
import '../data/db/database.dart';
import '../data/providers.dart';
import '../features/pomodoro/pomodoro_controller.dart';
import '../features/sync/application/account_controller.dart';
import '../features/sync/application/sync_service.dart';
import '../features/tasks/alarms.dart';
import '../features/tasks/daily_reminders_providers.dart';
import '../features/tasks/routine_rollover.dart';
import '../features/tasks/task_providers.dart';
import 'account/browser_account_api.dart';
import 'account/token_store.dart';
import 'desktop_frame.dart';
import 'desktop_notifications.dart';
import 'desktop_platform.dart';
import 'desktop_scheduler.dart';
import 'desktop_settings.dart';
import 'desktop_window.dart';
import 'tray/tray_controller.dart';
import 'tray/tray_model.dart';

/// Com o app aberto o dia todo, olha a nuvem de tempos em tempos.
const desktopSyncInterval = Duration(minutes: 5);

/// Quanto esperar o último envio ao encerrar.
const _quitSyncLimit = Duration(seconds: 6);

/// Abertura no computador: janela, ícone na barra e avisos com o app aberto.
Future<void> runDesktop() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Pasta de dados do app (no Linux, `~/.local/share/<id do app>`).
  final support = await getApplicationSupportDirectory();

  late final ProviderContainer container;
  late final DesktopWindow window;
  late final TrayController tray;
  final notifications = DesktopNotifications();
  final scheduler = DesktopScheduler(
    show: (alarm) => notifications.show(alarm, desktopL10n(container)),
    hide: notifications.hide,
  );

  var quitting = false;
  Future<void> quit() async {
    if (quitting) return;
    quitting = true;
    // Melhor esforço: envia o que falta (se não der, sobe na próxima vez).
    try {
      await container
          .read(syncServiceProvider.notifier)
          .sync()
          .timeout(_quitSyncLimit);
    } on Object {
      // Fica pendente no banco.
    }
    scheduler.dispose();
    await tray.dispose();
    await window.destroy();
  }

  container = await bootstrap(
    platform: const DesktopPlatform(),
    db: AppDatabase.open(directory: () async => support),
    overrides: [
      // Sem barra configurável: todas as telas estão no menu lateral.
      navTabsProvider.overrideWithValue(NavTab.values),
      alarmSchedulerProvider.overrideWithValue(scheduler),
      screenAwakeProvider.overrideWithValue((_) async {}),
      syncPollIntervalProvider.overrideWithValue(desktopSyncInterval),
      quitAppProvider.overrideWithValue(quit),
      googleAccountApiProvider.overrideWithValue(
        BrowserAccountApi(
          store: TokenStore(
            () async => File('${support.path}/google_access.json'),
          ),
          openUrl: (url) =>
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        ),
      ),
    ],
  );

  window = DesktopWindow(
    shouldHide: () async =>
        tray.available &&
        await container
                .read(settingsRepositoryProvider)
                .getString(DesktopKeys.keepInTray) !=
            'false',
    onQuit: quit,
  );
  final router = container.read(routerProvider);
  final navigator = NotificationNavigator(
    router,
    readNavTabs: () => NavTab.values,
  );
  tray = TrayController(
    container,
    iconDirectory: Directory('${support.path}/tray'),
    onCommand: (command, taskId) {
      if (command == TrayCommand.quit) {
        quit();
        return;
      }
      window.open();
      switch (command) {
        case TrayCommand.openPomodoro:
          router.go(NavTab.pomodoro.tabRoute);
        case TrayCommand.openTask:
          router.push(Routes.task(taskId!));
        case TrayCommand.newTask:
          router.push(Routes.newTask(date: container.read(todayProvider)));
        default:
          break;
      }
    },
  );

  await window.start();
  try {
    await notifications.init(
      l10n: desktopL10n(container),
      onOpen: (payload) {
        window.open();
        navigator.open(payload);
      },
      onAction: (action, taskId) => handleAlarmAction(
        actionId: action,
        taskId: taskId,
        repo: container.read(tasksRepositoryProvider),
        scheduler: scheduler,
        now: DateTime.now(),
        allDayHour: container.read(alarmSyncProvider).allDayHour,
        lang: langOfLocale(container.read(appLocaleProvider)),
      ),
    );
  } on Object {
    // Sem servidor de notificações: o app funciona, só não avisa.
  }
  container.listen(desktopRemindersProvider, (_, next) {
    scheduler.taskReminders = next.value ?? true;
  }, fireImmediately: true);
  container.read(alarmSyncProvider);
  container.read(dailyReminderSyncProvider);
  container.read(routineRolloverProvider);
  // Vivo mesmo com a janela escondida (nenhuma tela olhando).
  container.listen(syncServiceProvider, (_, _) {});

  startApp(container);
  await tray.start();
}
