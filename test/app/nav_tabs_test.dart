import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/app/nav_tabs.dart';
import 'package:my_cadence/features/sync/domain/snapshot.dart';

void main() {
  test('padrão tem 5 abas válidas e o ajuste é local do aparelho', () {
    expect(defaultNavTabs, [
      NavTab.today,
      NavTab.tasks,
      NavTab.agenda,
      NavTab.pomodoro,
      NavTab.stats,
    ]);
    expect(isValidNavTabs(defaultNavTabs), isTrue);
    expect(isDefaultNavTabs(defaultNavTabs), isTrue);
    expect(isLocalSetting(navTabsSettingKey), isTrue);
  });

  test('isValidNavTabs valida mínimo (3), máximo (5) e duplicadas', () {
    expect(isValidNavTabs([NavTab.today, NavTab.tasks]), isFalse);
    expect(isValidNavTabs([NavTab.today, NavTab.tasks, NavTab.agenda]), isTrue);
    expect(isValidNavTabs(NavTab.values), isTrue);
    expect(isValidNavTabs([NavTab.today, NavTab.today, NavTab.tasks]), isFalse);
  });

  test(
    'normalizeNavTabs ignora desconhecidas, remove duplicadas e aplica limites',
    () {
      expect(parseNavTabs(null), defaultNavTabs);
      expect(parseNavTabs(''), defaultNavTabs);
      expect(parseNavTabs('   '), defaultNavTabs);

      expect(parseNavTabs('pomodoro, invalida, stats, today'), [
        NavTab.pomodoro,
        NavTab.stats,
        NavTab.today,
      ]);

      expect(parseNavTabs('stats,today,stats,pomodoro,today'), [
        NavTab.stats,
        NavTab.today,
        NavTab.pomodoro,
      ]);

      // Barra salva quando ainda havia Revisar e Books: elas saem.
      expect(parseNavTabs('today,review,tasks,books,agenda'), [
        NavTab.today,
        NavTab.tasks,
        NavTab.agenda,
      ]);
      expect(parseNavTabs('today,review,books'), defaultNavTabs);

      // Menos que o mínimo volta ao padrão.
      expect(parseNavTabs('today,tasks'), defaultNavTabs);
      expect(parseNavTabs('foo,bar,baz'), defaultNavTabs);
      expect(parseNavTabs('today,today,today'), defaultNavTabs);
    },
  );

  test('encodeNavTabs e parseNavTabs fazem ida e volta sem perda', () {
    const custom = [
      NavTab.pomodoro,
      NavTab.today,
      NavTab.tasks,
      NavTab.agenda,
      NavTab.stats,
    ];
    final encoded = encodeNavTabs(custom);
    expect(encoded, 'pomodoro,today,tasks,agenda,stats');
    expect(parseNavTabs(encoded), custom);
  });

  test('drawerNavTabs devolve as telas fora da barra na ordem canônica', () {
    expect(drawerNavTabs(defaultNavTabs), isEmpty);
    expect(drawerNavTabs([NavTab.stats, NavTab.pomodoro, NavTab.tasks]), [
      NavTab.today,
      NavTab.agenda,
    ]);
  });

  test('canToggleNavTab e toggleNavTab respeitam mínimo 3 e máximo 5', () {
    final four = toggleNavTab(defaultNavTabs, NavTab.stats);
    expect(four, [NavTab.today, NavTab.tasks, NavTab.agenda, NavTab.pomodoro]);

    final three = toggleNavTab(four, NavTab.agenda);
    expect(three, [NavTab.today, NavTab.tasks, NavTab.pomodoro]);
    // No mínimo (3): não pode desligar, pode ligar.
    expect(canToggleNavTab(three, NavTab.today), isFalse);
    expect(toggleNavTab(three, NavTab.today), three);
    expect(canToggleNavTab(three, NavTab.stats), isTrue);
    expect(toggleNavTab(three, NavTab.stats), [...three, NavTab.stats]);
  });

  test('reorderNavTabs move itens mantendo os demais na ordem', () {
    const start = [NavTab.today, NavTab.tasks, NavTab.agenda, NavTab.stats];
    expect(reorderNavTabs(start, 2, 0), [
      NavTab.agenda,
      NavTab.today,
      NavTab.tasks,
      NavTab.stats,
    ]);
    expect(reorderNavTabs(start, 0, 3), [
      NavTab.tasks,
      NavTab.agenda,
      NavTab.stats,
      NavTab.today,
    ]);
    expect(reorderNavTabs(start, 1, 1), start);
    expect(reorderNavTabs(start, -1, 2), start);
    expect(reorderNavTabs(start, 0, 9), start);
    expect(isDefaultNavTabs(reorderNavTabs(defaultNavTabs, 0, 1)), isFalse);
  });
}
