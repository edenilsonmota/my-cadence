import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../app/l10n/l10n.dart';
import '../core/notifications.dart';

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
    ),
    onDidReceiveNotificationResponse: (response) {
      final action = response.actionId;
      if (action != null && action.isNotEmpty) {
        onAction(action, response.payload);
      } else if (response.payload case final payload?) {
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
        linux: LinuxNotificationDetails(
          urgency: alarm.kind == AlarmKind.taskAlarm
              ? LinuxNotificationUrgency.critical
              : LinuxNotificationUrgency.normal,
          sound: alarm.sound ? ThemeLinuxSound('complete') : null,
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
