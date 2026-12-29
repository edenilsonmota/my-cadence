import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_cadence/app/router.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/repositories/settings_repository.dart';
import 'package:my_cadence/desktop/desktop_platform.dart';
import 'package:my_cadence/features/google_calendar/data/google_calendar_api.dart';
import 'package:my_cadence/features/google_calendar/domain/google_event.dart';
import 'package:my_cadence/features/google_calendar/google_calendar_providers.dart';
import 'package:my_cadence/features/google_calendar/presentation/google_event_views.dart';
import 'package:my_cadence/features/sync/application/account_controller.dart';
import 'package:my_cadence/features/sync/data/google_account.dart';
import 'package:my_cadence/shared/widgets/form_controls.dart';

import '../../helpers/fake_google_calendar.dart';
import '../../helpers/fake_sync.dart';
import '../../helpers/pump_app.dart';

const account = AccountInfo(id: '42', email: 'eu@exemplo.com', name: 'Eu');

FakeGoogleCalendarApi google() => FakeGoogleCalendarApi(
  list: const [
    GoogleCalendarInfo(id: 'eu', name: 'Pessoal', primary: true),
    GoogleCalendarInfo(id: 'fer', name: 'Feriados', selected: false),
  ],
  items: [
    GoogleEvent(
      id: 'dentista',
      calendarId: 'eu',
      title: 'Dentista',
      start: DateTime(2026, 11, 23, 14),
      end: DateTime(2026, 11, 23, 15),
      allDay: false,
    ),
    for (var m = 9; m <= 12; m++)
      GoogleEvent(
        id: 'aluguel-$m',
        calendarId: 'eu',
        title: 'Aluguel',
        start: DateTime(2026, m, 23, 9),
        end: DateTime(2026, m, 23, 10),
        allDay: false,
        seriesId: 'aluguel',
      ),
    GoogleEvent(
      id: 'feriado',
      calendarId: 'fer',
      title: 'Feriado',
      start: DateTime(2026, 11, 23),
      end: DateTime(2026, 11, 24),
      allDay: true,
    ),
  ],
  rules: {
    'aluguel': GoogleSeries(
      start: DateTime(2026, 9, 23, 9),
      recurrence: const ['RRULE:FREQ=MONTHLY'],
    ),
  },
);

Future<void> connected(AppDatabase db, {bool on = true}) async {
  final settings = SettingsRepository(db.settingsDao);
  await settings.setString(SyncKeys.account, account.toJson());
  await settings.setString('calendar.mode', 'dia');
  if (on) await settings.setString(GoogleCalendarKeys.enabled, 'true');
}

void go(WidgetTester tester, String route, {bool push = false}) {
  final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
  push ? router.push(route) : router.go(route);
}

void main() {
  testWidgets('sem conta, a opção fica desligada e explica', (tester) async {
    await pumpApp(tester);
    go(tester, Routes.googleCalendar, push: true);
    await settle(tester);
    expect(find.textContaining('Conecte sua conta'), findsWidgets);
    expect(find.textContaining('É só para ver'), findsOneWidget);
    await tester.tap(find.byType(Switch), warnIfMissed: false);
    await settle(tester);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('ligar pede a permissão e escolhe as agendas', (tester) async {
    final api = google();
    final accounts = FakeAccountApi(configured: true, account: account)
      ..denyCalendar = true;
    await pumpApp(
      tester,
      seed: (db) => connected(db, on: false),
      accountApi: accounts,
      calendarApi: api,
    );
    go(tester, Routes.settings, push: true);
    await settle(tester);
    expect(find.text('Desligado'), findsOneWidget);
    await tester.tap(find.text('Sincronizar Google Agenda'));
    await settle(tester);

    // Recusou: continua desligado.
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(find.textContaining('Falta a permissão'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(api.fetched, isEmpty);

    accounts.denyCalendar = false;
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    // A que está escondida no Google começa escondida aqui.
    bool on(String name) =>
        tester.widget<ChoiceRow>(find.widgetWithText(ChoiceRow, name)).selected;
    expect((on('Pessoal'), on('Feriados')), (true, false));
    expect(api.fetched, [('eu', 2026)]);
    await tester.tap(find.text('Feriados'));
    await settle(tester);
    expect(on('Feriados'), isTrue);
    expect(api.fetched, contains(('fer', 2026)));
  });

  testWidgets('mostra na agenda, também sem internet, e some ao desligar', (
    tester,
  ) async {
    final api = google();
    final cache = MemoryGoogleCalendarCache();
    Future<void> open() => pumpApp(
      tester,
      seed: connected,
      accountApi: FakeAccountApi(configured: true, account: account),
      calendarApi: api,
      calendarCache: cache,
    );
    await open();
    go(tester, Routes.agenda);
    await settle(tester);
    expect(find.widgetWithText(GoogleEventBlock, 'Dentista'), findsOneWidget);
    expect(find.text('Feriado'), findsNothing);
    expect(cache.text, isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
    api.problem = GoogleCalendarProblem.offline;
    await open();
    go(tester, Routes.agenda);
    await settle(tester);
    expect(find.widgetWithText(GoogleEventBlock, 'Dentista'), findsOneWidget);

    go(tester, Routes.googleCalendar, push: true);
    await settle(tester);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(cache.text, isNull);
    go(tester, Routes.agenda);
    await settle(tester);
    expect(find.byType(GoogleEventBlock), findsNothing);
  });

  testWidgets('avisa que já há algo no horário, sem impedir', (tester) async {
    final db = await pumpApp(
      tester,
      seed: connected,
      accountApi: FakeAccountApi(configured: true, account: account),
      calendarApi: google(),
    );
    go(tester, Routes.newTask(at: DateTime(2026, 11, 23, 14, 30)), push: true);
    await settle(tester);
    expect(
      find.text('Nesse horário você já tem Dentista, das 14:00 às 15:00.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).first, 'Ligar');
    await settle(tester);
    await tester.tap(find.text('Criar tarefa').last);
    await settle(tester);
    final tasks = await tester.runAsync(() => db.select(db.tasks).get());
    expect(tasks!.single.title, 'Ligar');
  });

  testWidgets('importa evento mensal como rotina, uma vez só', (tester) async {
    final db = await pumpApp(
      tester,
      seed: connected,
      accountApi: FakeAccountApi(configured: true, account: account),
      calendarApi: google(),
      clock: () => DateTime(2026, 11, 23, 9),
    );
    go(tester, Routes.agenda);
    await settle(tester);
    await tester.tap(find.widgetWithText(GoogleEventBlock, 'Aluguel'));
    await settle(tester);
    expect(find.text('Pessoal'), findsOneWidget);
    expect(find.textContaining('todo mês, dia 23'), findsOneWidget);
    await tester.tap(find.text('Importar para o Cadence'));
    await settle(tester);
    expect(find.text('Todo mês, dia 23'), findsOneWidget);
    // O próprio evento não conta como conflito.
    expect(find.textContaining('Nesse horário'), findsNothing);
    await tester.tap(find.text('Criar tarefa'));
    await settle(tester);

    final task = (await tester.runAsync(() => db.select(db.tasks).get()))!
        .single;
    expect(task.recurrenceRule, 'FREQ=MONTHLY;BYMONTHDAY=23');
    expect(task.startAt, DateTime(2026, 11, 23, 9));
    expect(task.dueAt, DateTime(2026, 11, 23, 10));
    // Na agenda fica só a tarefa.
    expect(find.widgetWithText(GoogleEventBlock, 'Aluguel'), findsNothing);
    expect(find.text('Aluguel'), findsOneWidget);
    expect(find.widgetWithText(GoogleEventBlock, 'Dentista'), findsOneWidget);

    // Excluir a tarefa devolve o evento.
    await tester.runAsync<void>(() => db.tasksDao.softDeleteTaskTree(task.id));
    await settle(tester);
    expect(find.widgetWithText(GoogleEventBlock, 'Aluguel'), findsOneWidget);
  });

  testWidgets('no computador, a semana mostra os eventos', (tester) async {
    await pumpApp(
      tester,
      platform: const DesktopPlatform(),
      size: const Size(1180, 780),
      seed: (db) async {
        await connected(db);
        await SettingsRepository(db.settingsDao)
            .setString('calendar.mode', 'mes');
      },
      accountApi: FakeAccountApi(configured: true, account: account),
      calendarApi: google(),
    );
    go(tester, Routes.agenda);
    await settle(tester);
    expect(find.widgetWithText(GoogleEventChip, 'Dentista'), findsOneWidget);
    await tester.tap(find.text('Semana').last);
    await settle(tester);
    await tester.tap(find.widgetWithText(GoogleEventBlock, 'Dentista'));
    await settle(tester);
    expect(find.text('Importar para o Cadence'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);
    expect(find.text('Importar para o Cadence'), findsNothing);
  });
}
