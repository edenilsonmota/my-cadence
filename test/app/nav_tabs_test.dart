import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/app/nav_tabs.dart';
import 'package:my_cadence/features/sync/domain/snapshot.dart';

void main() {
  test('padrão tem 4 abas válidas e o ajuste é local do aparelho', () {
    expect(defaultNavTabs, [
      NavTab.tasks,
      NavTab.agenda,
      NavTab.pomodoro,
      NavTab.stats,
    ]);
    expect(isValidNavTabs(defaultNavTabs), isTrue);
    expect(isDefaultNavTabs(defaultNavTabs), isTrue);
    expect(isLocalSetting(navTabsSettingKey), isTrue);
  });

  test('isValidNavTabs valida mínimo (3), máximo (4) e duplicadas', () {
    expect(isValidNavTabs([NavTab.tasks, NavTab.agenda]), isFalse);
    expect(isValidNavTabs([NavTab.tasks, NavTab.agenda, NavTab.stats]), isTrue);
    expect(isValidNavTabs(NavTab.values), isTrue);
    expect(
      isValidNavTabs([NavTab.tasks, NavTab.tasks, NavTab.agenda]),
      isFalse,
    );
  });

  test(
    'normalizeNavTabs ignora desconhecidas, duplicadas e aplica o mínimo',
    () {
      expect(parseNavTabs(null), defaultNavTabs);
      expect(parseNavTabs('   '), defaultNavTabs);
      expect(parseNavTabs('pomodoro, invalida, stats, tasks'), [
        NavTab.pomodoro,
        NavTab.stats,
        NavTab.tasks,
      ]);
      expect(parseNavTabs('stats,tasks,stats,pomodoro,tasks'), [
        NavTab.stats,
        NavTab.tasks,
        NavTab.pomodoro,
      ]);
      expect(parseNavTabs('tasks,review,books'), defaultNavTabs);
      expect(parseNavTabs('foo,bar,baz'), defaultNavTabs);
    },
  );

  test('a antiga aba Hoje vira Tarefas, no mesmo lugar', () {
    // A barra continua com 4: a vaga vai para a tela que estava fora.
    expect(parseNavTabs('today,stats,agenda,tasks'), [
      NavTab.tasks,
      NavTab.stats,
      NavTab.agenda,
      NavTab.pomodoro,
    ]);
    expect(parseNavTabs('today,tasks,agenda'), [
      NavTab.tasks,
      NavTab.agenda,
      NavTab.pomodoro,
    ]);
    expect(parseNavTabs('agenda,today,stats'), [
      NavTab.agenda,
      NavTab.tasks,
      NavTab.stats,
    ]);
    expect(parseNavTabs('today,tasks,agenda,pomodoro,stats'), defaultNavTabs);
  });

  test('encodeNavTabs e parseNavTabs fazem ida e volta sem perda', () {
    const custom = [NavTab.pomodoro, NavTab.tasks, NavTab.stats];
    expect(encodeNavTabs(custom), 'pomodoro,tasks,stats');
    expect(parseNavTabs(encodeNavTabs(custom)), custom);
  });

  test('drawerNavTabs devolve as telas fora da barra na ordem canônica', () {
    expect(drawerNavTabs(defaultNavTabs), isEmpty);
    expect(drawerNavTabs([NavTab.stats, NavTab.pomodoro, NavTab.tasks]), [
      NavTab.agenda,
    ]);
  });

  test('canToggleNavTab e toggleNavTab respeitam o mínimo de 3', () {
    final three = toggleNavTab(defaultNavTabs, NavTab.agenda);
    expect(three, [NavTab.tasks, NavTab.pomodoro, NavTab.stats]);
    expect(canToggleNavTab(three, NavTab.tasks), isFalse);
    expect(toggleNavTab(three, NavTab.tasks), three);
    expect(toggleNavTab(three, NavTab.agenda), [...three, NavTab.agenda]);
  });

  test('reorderNavTabs move itens mantendo os demais na ordem', () {
    const start = defaultNavTabs;
    expect(reorderNavTabs(start, 2, 0), [
      NavTab.pomodoro,
      NavTab.tasks,
      NavTab.agenda,
      NavTab.stats,
    ]);
    expect(reorderNavTabs(start, 1, 1), start);
    expect(reorderNavTabs(start, -1, 2), start);
    expect(reorderNavTabs(start, 0, 9), start);
    expect(isDefaultNavTabs(reorderNavTabs(defaultNavTabs, 0, 1)), isFalse);
  });
}
