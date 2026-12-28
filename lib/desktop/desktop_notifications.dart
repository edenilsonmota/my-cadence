import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../app/l10n/l10n.dart';
import '../core/notifications.dart';

/// O que foi tocado no aviso: um botão ([action]) ou o próprio aviso.
///
/// O Linux separa o botão do conteúdo. O Windows manda um texto só, repetido
/// nos dois campos; por isso os botões de lá levam "ação|tarefa".
({String? action, String? payload}) readNotificationTap(
  String? actionId,
  String? payload,
) {
  const actions = {
    AlarmActions.complete,
    AlarmActions.snooze,
    AlarmActions.snooze1h,
  };
  final parts = (actionId ?? '').split('|');
  if (actions.contains(parts.first)) {
    return (
      action: parts.first,
      payload: parts.length > 1 ? parts[1] : payload,
    );
  }
  return (action: null, payload: payload == '' ? null : payload);
}

/// Mostra avisos na central de notificações do computador.
class DesktopNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();

  /// [onOpen]: clicou no aviso. [onAction]: clicou num botão dele.
  Future<void> init({
    required AppLocalizations l10n,
    required void Function(String payload) onOpen,
    required void Function(String actionId, String? payload) onAction,
  }) => _plugin.initialize(
    settings: InitializationSettings(
      linux: LinuxInitializationSettings(
        defaultActionName: l10n.desktopOpen,
        defaultIcon: AssetsLinuxIcon('assets/branding/logo.png'),
      ),
      // Identidade fixa: se mudar, o Windows trata como outro app.
      windows: const WindowsInitializationSettings(
        appName: 'Cadence',
        appUserModelId: 'com.nextinfor.mycadence',
        guid: 'c0d3a6b2-6a53-4c19-9c58-3f0a7f3be4d1',
        groupName: 'cadence',
      ),
    ),
    onDidReceiveNotificationResponse: (response) {
      final tap = readNotificationTap(response.actionId, response.payload);
      if (tap.action case final action?) {
        onAction(action, tap.payload);
      } else if (tap.payload case final payload?) {
        onOpen(payload);
      }
    },
  );

  Future<void> show(AlarmSpec alarm, AppLocalizations l10n) {
    final isTask =
        alarm.kind == AlarmKind.task || alarm.kind == AlarmKind.taskAlarm;
    return _plugin.show(
      id: alarm.id,
      title: alarm.title,
      body: alarm.body,
      payload: alarm.payload,
      notificationDetails: NotificationDetails(
        windows: WindowsNotificationDetails(
          // O cenário "alarm" repete o som de alarme do Windows até responder.
          audio: alarm.sound ? null : WindowsNotificationAudio.silent(),
          scenario: alarm.kind == AlarmKind.taskAlarm
              ? WindowsNotificationScenario.alarm
              : null,
          actions: [
            if (isTask) ...[
              WindowsAction(
                content: l10n.actionComplete,
                arguments: '${AlarmActions.complete}|${alarm.payload}',
              ),
              if (alarm.canSnooze)
                WindowsAction(
                  content: l10n.desktopSnooze10,
                  arguments: '${AlarmActions.snooze}|${alarm.payload}',
                ),
            ],
          ],
        ),
        linux: LinuxNotificationDetails(
          urgency: alarm.kind == AlarmKind.taskAlarm
              ? LinuxNotificationUrgency.critical
              : LinuxNotificationUrgency.normal,
          sound: alarm.sound
              ? ThemeLinuxSound(
                  alarm.kind == AlarmKind.taskAlarm
                      ? 'alarm-clock-elapsed'
                      : 'complete',
                )
              : null,
          suppressSound: !alarm.sound,
          actions: [
            if (isTask) ...[
              LinuxNotificationAction(
                key: AlarmActions.complete,
                label: l10n.actionComplete,
              ),
              if (alarm.canSnooze)
                LinuxNotificationAction(
                  key: AlarmActions.snooze,
                  label: l10n.desktopSnooze10,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> hide(int id) async {
    try {
      await _plugin.cancel(id: id);
    } on Object {
      // Sem servidor de notificações: nada a esconder.
    }
  }
}
