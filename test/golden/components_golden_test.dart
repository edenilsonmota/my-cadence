import 'package:drift/drift.dart'
    show DatabaseConnection, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/app/clock.dart';
import 'package:my_cadence/app/l10n/l10n.dart';
import 'package:my_cadence/app/theme/app_theme.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/providers.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/features/tasks/task_providers.dart';
import 'package:my_cadence/features/tasks/widgets/task_tile.dart';
import 'package:my_cadence/shared/widgets/appearance_picker.dart';
import 'package:my_cadence/shared/widgets/bar_chart.dart';
import 'package:my_cadence/shared/widgets/form_controls.dart';
import 'package:my_cadence/shared/widgets/insight_card.dart';
import 'package:my_cadence/shared/widgets/metric_card.dart';
import 'package:my_cadence/shared/widgets/metric_tiles.dart';
import 'package:my_cadence/shared/widgets/occurrence_strip.dart';
import 'package:my_cadence/shared/widgets/tag_chip.dart';

import '../helpers/golden_fonts.dart';
import '../helpers/pump_app.dart' show FixedToday;

final today = DateTime(2026, 11, 24);

/// Os componentes do catálogo, comparados com as imagens de referência em
/// `test/golden/goldens/`. Atualizar: `flutter test --update-goldens test/golden`.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(loadGoldenFonts);

  Future<void> pumpComponent(
    WidgetTester tester,
    Brightness brightness,
    Widget child, {
    AppDatabase? db,
    Size size = const Size(360, 200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (db != null) databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(
            () => today.add(const Duration(hours: 12)),
          ),
          todayProvider.overrideWith(() => FixedToday(today)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(brightness),
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [
            Locale('pt', 'BR'),
            Locale('en'),
            Locale('es'),
          ],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: child),
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  for (final b in Brightness.values) {
    testWidgets('item de tarefa (${b.name})', (tester) async {
      final db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      addTearDown(() async {
        // Desmonta antes de fechar, para encerrar as consultas observadas.
        await tester.pumpWidget(const SizedBox.shrink());
        await db.close();
      });
      late Task task;
      await tester.runAsync(() async {
        final repo = TasksRepository(db.tasksDao, db.tagsDao);
        final id = await repo.createTask(
          title: 'Estudar FSRS',
          dueAt: DateTime(2026, 11, 24, 15),
          hasTime: true,
          priority: 3,
          colorKey: 'violeta',
          iconKey: 'brain',
          recurrenceRule: 'FREQ=DAILY',
          reminderMinutesBefore: 10,
        );
        await repo.createTask(title: 'Parte 1', parentId: id);
        task = (await repo.getTask(id))!;
      });
      await pumpComponent(
        tester,
        b,
        Column(
          children: [
            TaskTile(task: task, today: today),
            TaskTile(
              task: task.copyWith(
                title: 'Atrasada e concluída',
                dueAt: Value(DateTime(2026, 11, 20)),
              ),
              today: today,
            ),
          ],
        ),
        db: db,
      );
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/task_tile_${b.name}.png'),
      );
    });

    testWidgets('chips de tag e cartões de indicador (${b.name})', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        b,
        const Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  TagChip(name: 'Faculdade', colorKey: 'azul'),
                  TagChip(name: 'Saúde', colorKey: 'verde'),
                  TagChip(name: 'Casa', colorKey: 'laranja'),
                ],
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      value: '1 h 20 min',
                      label: 'Esta semana',
                      delta: '+15 min vs anterior',
                      deltaUp: true,
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: MetricCard(value: '91%', label: 'Acerto (30 dias)'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/tag_metric_${b.name}.png'),
      );
    });

    testWidgets('controles de formulário e barras (${b.name})', (tester) async {
      await pumpComponent(
        tester,
        b,
        Builder(
          builder: (context) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SegmentRow<int>(
                options: const [
                  (0, 'Não repete'),
                  (1, 'Todo dia'),
                  (2, 'Alguns dias'),
                ],
                selected: 2,
                onSelected: (_) {},
              ),
              const SizedBox(height: 12),
              ToggleGrid<int>(
                columns: 2,
                options: [
                  (
                    value: 0,
                    label: 'estudos',
                    dot: context.palette.byName('violeta').strong,
                  ),
                  (
                    value: 1,
                    label: 'fitness',
                    dot: context.palette.byName('rosa').strong,
                  ),
                  (
                    value: 2,
                    label: 'inglês',
                    dot: context.palette.byName('lima').strong,
                  ),
                ],
                selected: const {1},
                onToggle: (_) {},
              ),
              const SizedBox(height: 12),
              WeekdayRow(selected: const {1, 3, 5}, onToggle: (_) {}),
              ChoiceRow(
                label: '15 min antes',
                detail: '14:45',
                multiple: true,
                selected: true,
                onTap: () {},
              ),
              StepperRow(
                label: 'Começa',
                value: '15:00',
                onDecrease: () {},
                onIncrease: () {},
              ),
              SwitchRow(
                label: 'Dia inteiro',
                detail: 'Sem hora marcada',
                value: true,
                onChanged: (_) {},
              ),
              FieldValueRow(
                icon: AppIcons.repeat,
                label: 'Repetir',
                value: 'Seg e sex',
                active: true,
                onTap: () {},
              ),
              const SizedBox(height: 20),
              SimpleBarChart(
                bars: const [
                  (value: 95, label: 'seg', semantics: ''),
                  (value: 125, label: 'ter', semantics: ''),
                  (value: 0, label: 'qua', semantics: ''),
                ],
                goal: 120,
                selected: null,
                onSelect: (_) {},
              ),
            ],
          ),
        ),
        size: const Size(360, 760),
      );
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/form_controls_${b.name}.png'),
      );
    });

    testWidgets('linhas e card que conversa (${b.name})', (tester) async {
      await pumpComponent(
        tester,
        b,
        ListView(
          padding: const EdgeInsets.all(24),
          children: [
            InsightCard(
              title: 'Sua semana até aqui',
              lines: const [
                'Você focou 6 h 20 min, 1 h 10 min a mais que na semana '
                    'passada até aqui.',
                'Quem puxou foi Trabalho, com 3 h 50 min.',
              ],
              onMore: () {},
            ),
            const SizedBox(height: 8),
            InsightCard(
              behind: true,
              title: 'O que ficou para trás',
              lines: const [
                '3 de 9 tarefas previstas até aqui ficaram sem fazer.',
                'Você deixou de fazer tarefas de Trabalho (2 de 5).',
              ],
              actionLabel: 'Reagendar',
              onAction: () {},
            ),
            const SizedBox(height: 8),
            const MetricTiles([
              (value: '6 h 20 min', label: 'Foco', color: null),
              (value: '12', label: 'Feitas', color: null),
              (value: '3', label: 'Não feitas', color: null),
            ]),
            LinkRow(
              icon: AppIcons.pomodoro,
              label: 'Pomodoro',
              detail: '25 min de foco, 5 de pausa',
              onTap: () {},
            ),
            LinkRow(
              icon: AppIcons.task,
              label: 'Tarefa apagada',
              trailing: TextButton(
                onPressed: () {},
                child: const Text('Restaurar'),
              ),
            ),
          ],
        ),
        size: const Size(360, 600),
      );
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/rows_insight_${b.name}.png'),
      );
    });

    testWidgets('dias da rotina (${b.name})', (tester) async {
      await pumpComponent(
        tester,
        b,
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              OccurrenceStrip(
                days: [
                  for (var d = 14; d <= 22; d++)
                    (day: DateTime(2026, 11, d), done: d % 3 != 0),
                ],
              ),
              const SizedBox(height: 16),
              OccurrenceStrip(
                days: [(day: DateTime(2026, 11, 22), done: true)],
              ),
            ],
          ),
        ),
      );
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/occurrence_strip_${b.name}.png'),
      );
    });

    testWidgets('seletor de ícone e cor (${b.name})', (tester) async {
      await pumpComponent(
        tester,
        b,
        Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showAppearancePicker(
                context,
                colorKey: 'teal',
                iconKey: 'book-open',
                inheritedColor: 'azul',
                inheritedIcon: AppIcons.task,
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
        size: const Size(360, 720),
      );
      await tester.tap(find.text('abrir'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/appearance_picker_${b.name}.png'),
      );
    });
  }
}
