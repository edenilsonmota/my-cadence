import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/desktop/desktop_notifications.dart';

void main() {
  test('Linux: botão e conteúdo chegam separados', () {
    expect(readNotificationTap('concluir', 'id1'), (
      action: 'concluir',
      payload: 'id1',
    ));
    expect(readNotificationTap(null, 'id1'), (action: null, payload: 'id1'));
    expect(readNotificationTap('', ''), (action: null, payload: null));
  });

  test('Windows: um texto só, repetido nos dois campos', () {
    expect(readNotificationTap('adiar|id1', 'adiar|id1'), (
      action: 'adiar',
      payload: 'id1',
    ));
    expect(readNotificationTap('id1', 'id1'), (action: null, payload: 'id1'));
    expect(readNotificationTap('pomodoro', 'pomodoro'), (
      action: null,
      payload: 'pomodoro',
    ));
  });
}
