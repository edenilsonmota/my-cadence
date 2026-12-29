import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/pomodoro_repository.dart';
import 'package:my_cadence/data/repositories/settings_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/desktop/desktop_platform.dart';
import 'package:my_cadence/features/calendar/calendar_providers.dart';
import 'package:my_cadence/features/calendar/day_list.dart';
import 'package:my_cadence/features/calendar/timeline_view.dart';
import 'package:my_cadence/mobile/cadence_navigation_bar.dart';

import '../../helpers/pump_app.dart';

// "Hoje" dos testes: segunda, 23/11/2026, meio-dia. A semana vai de 23 a 29, a
// 56 dp por hora, rolada para começar às 11h; embaixo, a lista do dia.
DateTime d(int day, [int h = 0, int m = 0]) => DateTime(2026, 11, day, h, m);

TasksRepository tasksOf(AppDatabase db) =>
    TasksRepository(db.tasksDao, db.tagsDao);

Future<void> goToAgenda(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(CadenceNavigationBar),
      matching: find.text('Agenda'),
    ),
  );
  await settle(tester);
}

Future<Task> taskNamed(
  WidgetTester tester,
  AppDatabase db,
  String title,
) async => (await tester.runAsync(
  () => (db.select(db.tasks)..where((t) => t.title.equals(title))).getSingle(),
))!;

/// O bloco (área com os gestos) que contém [title], na linha do tempo.
Finder blockOf(String title) => find
    .ancestor(
      of: find.descendant(
        of: find.byType(TimelineView),
        matching: find.text(title),
      ),
      matching: find.byType(GestureDetector),
    )
    .first;

/// Bloco estreito da semana no celular, que mostra só a hora.
Finder narrowBlockAt(String time) => find.descendant(
  of: find.byType(TimelineView),
  matching: find.widgetWithText(NarrowBlockTime, time),
);

Finder inPane(String text, {bool skipOffstage = true}) => find.descendant(
  of: find.byType(DayPane),
  matching: find.text(text, skipOffstage: skipOffstage),
  skipOffstage: skipOffstage,
);

Future<void> showMode(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await settle(tester);
}

/// Toque longo em [at], arrasta [by] e solta.
Future<void> longDrag(WidgetTester tester, Offset at, Offset by) async {
  final gesture = await tester.startGesture(at);
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
  await gesture.moveBy(by / 2);
  await tester.pump();
  await gesture.moveBy(by / 2);
  await tester.pump();
  await gesture.up();
  await settle(tester);
}

void main() {
  testWidgets('semana mostra os 7 dias e a lista do dia escolhido', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final tasks = tasksOf(db);
        await tasks.createTask(
          title: 'Reunião',
          startAt: d(23, 14),
          dueAt: d(23, 15),
          hasTime: true,
        );
        await tasks.createTask(title: 'Aniversário', dueAt: d(24));
        await tasks.createTask(
          title: 'Correr',
          kind: TaskKind.rotina,
          dueAt: d(23, 18),
          hasTime: true,
          recurrenceRule: 'FREQ=DAILY',
        );
        await tasks.createTask(title: 'Fora', dueAt: d(27, 14), hasTime: true);
      },
    );
    await goToAgenda(tester);

    expect(find.text('Novembro'), findsOneWidget);
    // Sem lugar para os nomes: cor e hora nos blocos, nomes na lista de hoje.
    expect(narrowBlockAt('14:00'), findsNWidgets(2)); // Reunião e Fora
    expect(narrowBlockAt('18:00'), findsNWidgets(7)); // real + 6 virtuais
    expect(find.bySemanticsLabel('1 item sem horário'), findsOneWidget);
    expect(inPane('Reunião'), findsOneWidget);
    expect(inPane('14:00–15:00'), findsOneWidget);
    expect(inPane('Aniversário'), findsNothing);

    await tester.tap(find.text('24'));
    await settle(tester);
    expect(inPane('Aniversário'), findsOneWidget);
    expect(inPane('Correr'), findsOneWidget);
    expect(inPane('Reunião'), findsNothing);
    await tester.tap(find.text('26'));
    await tester.pump();
    await tester.tap(find.text('23'));
    await settle(tester);

    // No Dia, o aviso da próxima tarefa.
    await showMode(tester, 'Dia');
    expect(
      find.textContaining(
        'Próxima tarefa em 2 h\n14:00 · Reunião',
        findRichText: true,
      ),
      findsOneWidget,
    );

    await tester.tap(blockOf('Reunião'));
    await settle(tester);
    expect(find.byTooltip('Mudar status'), findsOneWidget); // detalhes
  });

  testWidgets('arrastar reagenda mantendo a duração; a borda muda o fim', (
    tester,
  ) async {
    final db = await pumpApp(
      tester,
      seed: (db) => tasksOf(db).createTask(
        title: 'Estudo',
        startAt: d(23, 14),
        dueAt: d(23, 15),
        hasTime: true,
      ),
    );
    await goToAgenda(tester);

    // Uma hora para baixo (56 dp) e um dia para a direita.
    const dayWidth = (360 - 48) / 7;
    await longDrag(
      tester,
      tester.getCenter(narrowBlockAt('14:00')),
      const Offset(dayWidth, 56),
    );
    var task = await taskNamed(tester, db, 'Estudo');
    expect((task.startAt, task.dueAt), (d(24, 15), d(24, 16)));

    // Borda de baixo: +30 min.
    await tester.tap(find.text('24'));
    await settle(tester);
    await showMode(tester, 'Dia');
    final block = tester.getRect(blockOf('Estudo'));
    await longDrag(
      tester,
      Offset(block.center.dx, block.bottom - 6),
      const Offset(0, 28),
    );
    task = await taskNamed(tester, db, 'Estudo');
    expect((task.startAt, task.dueAt), (d(24, 15), d(24, 16, 30)));
  });

  testWidgets('arrastar ocorrência virtual reagenda a rotina inteira', (
    tester,
  ) async {
    final db = await pumpApp(
      tester,
      seed: (db) => tasksOf(db).createTask(
        title: 'Ler',
        kind: TaskKind.rotina,
        dueAt: d(23, 14),
        hasTime: true,
        recurrenceRule: 'FREQ=DAILY',
      ),
    );
    await goToAgenda(tester);

    await longDrag(
      tester,
      tester.getCenter(narrowBlockAt('14:00').at(1)), // dia 24
      const Offset(0, -56),
    );
    final task = await taskNamed(tester, db, 'Ler');
    expect(task.dueAt, d(23, 13));
    expect(
      find.text('Rotina reagendada (todas as ocorrências).'),
      findsOneWidget,
    );
  });

  testWidgets('toque longo em horário vazio cria tarefa ali (15 min)', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await goToAgenda(tester);

    // 12:20 no primeiro dia: o topo da grade está em 11h.
    final grid = tester.getTopLeft(
      find.descendant(
        of: find.byType(TimelineView),
        matching: find.byType(SingleChildScrollView),
      ),
    );
    final y = grid.dy + (12 - 11) * 56 + 20 * 56 / 60;
    await tester.longPressAt(Offset(grid.dx + 48 + 20, y));
    await settle(tester);

    expect(
      find.text('Hoje, das 12:15 às 13:15. Lembrete: na hora.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).first, 'Ligar');
    await settle(tester);
    await tester.tap(find.text('Criar tarefa').last);
    await settle(tester);

    final task = await taskNamed(tester, db, 'Ligar');
    expect(
      (task.startAt, task.dueAt, task.hasTime),
      (d(23, 12, 15), d(23, 13, 15), true),
    );
    expect(find.text('Ligar'), findsOneWidget); // de volta à agenda
  });

  testWidgets('mês: bolinhas, lembra o modo e a lista mostra tudo', (
    tester,
  ) async {
    final db = await pumpApp(
      tester,
      seed: (db) async {
        final tasks = tasksOf(db);
        for (var i = 1; i <= 5; i++) {
          await tasks.createTask(
            title: 'T$i',
            dueAt: d(25, 8 + i),
            hasTime: true,
          );
        }
      },
    );
    await goToAgenda(tester);
    await showMode(tester, 'Mês');

    expect(find.bySemanticsLabel('25, 5 itens'), findsOneWidget);
    expect(find.text('Nada neste dia.'), findsOneWidget); // hoje, dia 23
    final saved = await tester.runAsync(
      () =>
          SettingsRepository(db.settingsDao)
              .getString(CalendarSettings.modeKey),
    );
    expect(saved, 'mes');

    await tester.tap(find.text('25'));
    await settle(tester);
    for (var i = 1; i <= 5; i++) {
      expect(inPane('T$i', skipOffstage: false), findsOneWidget);
    }
    await tester.tap(find.text('Abrir o dia'));
    await settle(tester);
    expect(find.byType(DayPane), findsNothing);
    expect(blockOf('T5'), findsOneWidget);
  });

  testWidgets('busca leva ao dia da tarefa', (tester) async {
    await pumpApp(
      tester,
      seed: (db) => tasksOf(
        db,
      ).createTask(title: 'Prova de cálculo', dueAt: d(10, 14), hasTime: true),
    );
    await goToAgenda(tester);
    await tester.tap(find.byTooltip('Buscar'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'calculo');
    await settle(tester);
    await tester.tap(find.text('Prova de cálculo'));
    await settle(tester);

    expect(find.text('Prova de cálculo'), findsOneWidget);
    expect(find.text('ter'), findsOneWidget); // visão Dia: 10/11 é terça
    // Volta para hoje.
    await tester.tap(find.byTooltip('Ir para hoje'));
    await settle(tester);
    expect(find.text('Prova de cálculo'), findsNothing);
  });

  testWidgets('camada de pomodoros mostra as sessões de foco', (tester) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final pomodoro = PomodoroRepository(db.pomodoroDao);
        final id = await pomodoro.startSession(
          kind: PomodoroKind.foco,
          plannedMinutes: 25,
          startedAt: d(23, 11, 10),
        );
        await pomodoro.finishSession(
          id,
          endedAt: d(23, 11, 35),
          completed: true,
        );
        await pomodoro.startSession(
          kind: PomodoroKind.pausaCurta,
          plannedMinutes: 5,
          startedAt: d(23, 11, 35),
        );
      },
    );
    await goToAgenda(tester);
    expect(find.byTooltip('Foco 11:10–11:35'), findsNothing);

    await tester.tap(find.byTooltip('Pomodoros realizados'));
    await settle(tester);
    expect(find.byTooltip('Foco 11:10–11:35'), findsOneWidget);
    expect(find.byType(Tooltip), findsWidgets);
  });

  testWidgets('deslizar troca de período e a linha do tempo continua viva', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        for (var day = 23; day < 45; day++) {
          await tasksOf(db)
              .createTask(title: 'T$day', dueAt: d(day, 14), hasTime: true);
        }
      },
    );
    await goToAgenda(tester);
    await showMode(tester, 'Dia');
    for (final expected in ['T24', 'T25']) {
      await tester.flingFrom(
        const Offset(300, 400),
        const Offset(-250, 0),
        1500,
      );
      await settle(tester);
      // Fora do dia de hoje (sem a linha da hora atual) a grade já chegou a
      // ficar com largura 0 e parar de receber toques.
      expect(find.text(expected).hitTestable(), findsOneWidget);
    }
    await tester.flingFrom(const Offset(100, 400), const Offset(250, 0), 1500);
    await settle(tester);
    expect(find.text('T24').hitTestable(), findsOneWidget);
    // Na semana, uma semana de cada vez.
    await showMode(tester, 'Semana');
    await tester.flingFrom(const Offset(300, 400), const Offset(-250, 0), 1500);
    await settle(tester);
    expect(inPane('T31'), findsOneWidget); // terça, 1º de dezembro
  });

  testWidgets('bloco curto (15 min) não estoura a altura', (tester) async {
    await pumpApp(
      tester,
      seed: (db) => tasksOf(db).createTask(
        title: 'Rápida com título comprido',
        startAt: d(23, 14),
        dueAt: d(23, 14, 15),
        hasTime: true,
      ),
    );
    await goToAgenda(tester);
    expect(find.text('Rápida com título comprido'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dia mostra todos os itens sem horário e conclui ali', (
    tester,
  ) async {
    const names = ['Água', 'Ler', 'Remédio', 'Alongar', 'Diário'];
    final db = await pumpApp(
      tester,
      seed: (db) async {
        await SettingsRepository(db.settingsDao)
            .setString(CalendarSettings.modeKey, 'dia');
        for (final n in names) {
          await tasksOf(db)
              .createTask(title: n, dueAt: d(23), recurrenceRule: 'FREQ=DAILY');
        }
      },
    );
    await goToAgenda(tester);
    expect(find.text('Sem horário · 5'), findsOneWidget);
    for (final n in names) {
      expect(find.text(n), findsOneWidget);
    }

    await tester.tap(find.bySemanticsLabel('Concluir').first);
    await settle(tester);
    final tasks = await tester.runAsync(() => db.select(db.tasks).get());
    expect(tasks!.where((t) => t.dueAt != d(23)), hasLength(1));
    // Continua na lista, feita.
    expect(find.text('Sem horário · 5'), findsOneWidget);
    expect(find.bySemanticsLabel('Concluir'), findsNWidgets(4));

    // Amanhã ainda é previsão: aparece, mas não há o que concluir. (A que foi
    // feita avançou pelo relógio de verdade, para depois.)
    await tester.tap(find.text('24'));
    await settle(tester);
    expect(find.text('Sem horário · 4'), findsOneWidget);
    expect(find.bySemanticsLabel('Concluir'), findsNothing);
  });

  testWidgets('muitos itens sem horário deixam lugar para as horas', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        await SettingsRepository(db.settingsDao)
            .setString(CalendarSettings.modeKey, 'dia');
        for (var i = 0; i < 20; i++) {
          await tasksOf(db).createTask(title: 'Item $i', dueAt: d(23));
        }
      },
    );
    await goToAgenda(tester);
    expect(find.text('Sem horário · 20'), findsOneWidget);
    expect(tester.getSize(find.byType(TimelineView)).height, greaterThan(150));
    expect(tester.takeException(), isNull);
  });

  testWidgets('no computador, nomes nos blocos e a lista ao lado', (
    tester,
  ) async {
    await pumpApp(
      tester,
      platform: const DesktopPlatform(),
      size: const Size(1180, 780),
      seed: (db) async {
        await tasksOf(db)
            .createTask(title: 'Reunião', dueAt: d(25, 14), hasTime: true);
        for (var i = 1; i <= 5; i++) {
          await tasksOf(db).createTask(title: 'S$i', dueAt: d(25));
        }
      },
    );
    await tester.tap(find.text('Agenda'));
    await settle(tester);
    expect(blockOf('Reunião'), findsOneWidget);
    await tester.tap(find.text('+2')); // o resto está na lista do dia
    await settle(tester);
    for (var i = 1; i <= 5; i++) {
      expect(inPane('S$i'), findsOneWidget);
    }
    expect(
      tester.getTopLeft(find.byType(DayPane)).dx,
      greaterThan(tester.getCenter(blockOf('Reunião')).dx),
    );
  });

  testWidgets('rotina feita continua no dia em que foi feita', (tester) async {
    final db = await pumpApp(
      tester,
      seed: (db) async {
        await SettingsRepository(db.settingsDao)
            .setString(CalendarSettings.modeKey, 'dia');
        final id = await tasksOf(
          db,
        ).createTask(title: 'Ler', dueAt: d(20), recurrenceRule: 'FREQ=DAILY');
        await tasksOf(db).completeTask(id, now: d(20, 10));
        await tasksOf(db).createTask(title: 'Evento', dueAt: d(20));
      },
    );
    await goToAgenda(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TimelineView)),
    );
    container.read(calendarDayProvider.notifier).show(d(20));
    await settle(tester);
    expect((await taskNamed(tester, db, 'Ler')).dueAt, isNot(d(20)));
    expect(find.text('Ler'), findsOneWidget);
    // O que é só daquele dia continua com o seu lugar.
    expect(find.text('Evento'), findsOneWidget);
  });
}
