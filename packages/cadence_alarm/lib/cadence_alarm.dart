/// Despertador do Cadence no Android: na hora, um serviço toca o som de alarme
/// do aparelho em repetição e volume alto e abre a tela com soneca, mesmo com
/// o app fechado e a tela bloqueada.
library;

import 'package:flutter/services.dart';

/// É um plugin (e não código da `MainActivity`) para valer também no isolate
/// que atende os botões das notificações com o app fechado.
abstract final class CadenceAlarm {
  static const _channel = MethodChannel('com.nextinfor.mycadence/alarm');

  /// Canal da notificação enquanto toca (sem som próprio: quem toca é o
  /// serviço). O mesmo nome está em `Ringing.kt`.
  static const channelId = 'alarmes_tocando';

  /// Agenda ou troca o alarme [id]. Se ele estiver tocando, para.
  static Future<void> schedule({
    required int id,
    required DateTime time,
    required String title,
    required String body,
    required String payload,
    required String lang,
    required bool isNag,
  }) => _channel.invokeMethod<void>('schedule', {
    'id': id,
    'time': time.millisecondsSinceEpoch,
    'title': title,
    'body': body,
    'payload': payload,
    'lang': lang,
    'nag': isNag,
  });

  /// Cancela o alarme [id], esteja agendado, na soneca ou tocando.
  static Future<void> cancel(int id) =>
      _channel.invokeMethod<void>('cancel', {'id': id});

  /// Cor de destaque (ARGB) da tela do alarme, que é nativa e abre sem o app.
  static Future<void> setAccent(int color) =>
      _channel.invokeMethod<void>('setAccent', {'color': color});

  static Future<Set<int>> pendingIds() async => {
    ...?await _channel.invokeListMethod<int>('pendingIds'),
  };
}
