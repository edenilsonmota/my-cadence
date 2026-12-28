import 'dart:async';
import 'dart:io';

import 'package:cadence_alarm/cadence_alarm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/bootstrap.dart';
import '../app/nav_tabs_providers.dart';
import '../app/notification_navigation.dart';
import '../app/router.dart';
import '../app/theme/app_theme.dart';
import '../app/theme/theme_providers.dart';
import '../core/notifications.dart';
import '../data/db/database.dart';
import '../data/providers.dart';
import '../features/calendar/calendar_providers.dart';
import '../features/tasks/alarms.dart';
import '../features/tasks/daily_reminders_providers.dart';
import '../features/tasks/routine_rollover.dart';
import 'home_widgets/home_widget_sync.dart';
import 'home_widgets/widget_navigation.dart';
import 'mobile_platform.dart';
import 'notification_actions.dart';
import 'share/share_intent_bridge.dart';

/// Abertura no celular: notificações do sistema, widgets da tela inicial e
/// "Compartilhar" de outros apps.
Future<void> runMobile() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = await bootstrap(
    platform: const MobilePlatform(),
    db: AppDatabase.open(),
  );

  // O payload é o id da tarefa, ou `pomodoro` para o fim de um ciclo.
  final navigator = NotificationNavigator(
    container.read(routerProvider),
    readNavTabs: () => container.read(navTabsProvider),
  );
  final notifications = NotificationService.instance;
  await notifications.init(
    onTap: navigator.open,
    onBackgroundAction: onNotificationActionInBackground,
  );
  // Reagenda todos os lembretes e passa a acompanhar as mudanças nas tarefas,
  // nos avisos diários opcionais e nos widgets da tela inicial.
  container.read(alarmSyncProvider);
  container.read(dailyReminderSyncProvider);
  container.read(homeWidgetSyncProvider);
  container.read(routineRolloverProvider);
  if (Platform.isAndroid) {
    // A tela do alarme é nativa e escura: usa a mesma cor do tema escuro.
    container.listen(
      themeSettingsProvider.select((s) => s.accent),
      (_, accent) => CadenceAlarm.setAccent(
        buildTheme(
          Brightness.dark,
          accent: accent,
        ).colorScheme.primary.toARGB32(),
      ),
      fireImmediately: true,
    );
  }

  final widgetNavigator = WidgetNavigator(
    container.read(routerProvider),
    readNavTabs: () => container.read(navTabsProvider),
    onSelectAgendaDay: (day) =>
        container.read(calendarDayProvider.notifier).show(day),
    onCompleteTask: (id) =>
        container.read(tasksRepositoryProvider).completeTask(id),
  );
  final widgetBridge = container.read(homeWidgetBridgeProvider);
  widgetBridge.setUriListener(widgetNavigator.open);

  final router = container.read(routerProvider);
  final shareBridge = container.read(shareIntentBridgeProvider);
  shareBridge.setListener(
    (payload) => router.push(Routes.share, extra: payload),
  );

  startApp(container);

  // App aberto por um toque na notificação, num widget ou via Compartilhar.
  final launchPayload = await notifications.launchPayload();
  if (launchPayload != null) navigator.open(launchPayload);
  final launchWidgetUri = await widgetBridge.consumeLaunchUri();
  if (launchWidgetUri != null) widgetNavigator.open(launchWidgetUri);
  final launchShare = await shareBridge.consumeInitialShare();
  if (launchShare != null) {
    unawaited(router.push(Routes.share, extra: launchShare));
  }
}
