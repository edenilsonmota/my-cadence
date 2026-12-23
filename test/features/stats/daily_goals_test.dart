import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/pomodoro_repository.dart';
import 'package:my_cadence/data/repositories/settings_repository.dart';
import 'package:my_cadence/features/stats/daily_goals.dart';
import 'package:my_cadence/shared/widgets/form_controls.dart';

import '../../helpers/pump_app.dart';

void main() {
  test('DailyGoals.fromMap lê e limita valores', () {
    expect(DailyGoals.fromMap(const {}).hasAny, isFalse);
    final g = DailyGoals.fromMap(const {DailyGoals.keyFocusMinutes: '60'});
    expect(g.focusMinutes, 60);
    expect(g.hasAny, isTrue);

    final clamped = DailyGoals.fromMap(const {
      DailyGoals.keyFocusMinutes: '-10',
    });
    expect(clamped.focusMinutes, 0);
  });

  test('computeDailyGoalsProgress calcula progresso de foco', () {
    final today = DateTime(2026, 11, 23);
    final now = DateTime(2026, 11, 23, 14);
    final sessions = [
      PomodoroSession(
        id: 's1',
        createdAt: today,
        updatedAt: today,
        dirty: true,
        kind: PomodoroKind.foco,
        plannedMinutes: 30,
        startedAt: DateTime(2026, 11, 23, 10),
        endedAt: DateTime(2026, 11, 23, 10, 30),
        pausedTotalMs: 0,
        completed: true,
        manual: false,
      ),
      // Pausa não conta para foco.
      PomodoroSession(
        id: 's2',
        createdAt: today,
        updatedAt: today,
        dirty: true,
        kind: PomodoroKind.pausaCurta,
        plannedMinutes: 5,
        startedAt: DateTime(2026, 11, 23, 10, 30),
        endedAt: DateTime(2026, 11, 23, 10, 35),
        pausedTotalMs: 0,
        completed: true,
        manual: false,
      ),
    ];

    final progress = computeDailyGoalsProgress(
      goals: const DailyGoals(focusMinutes: 60),
      sessions: sessions,
      today: today,
      now: now,
    );
    expect(progress.focus.current, 30);
    expect(progress.focus.fraction, 0.5);
    expect(progress.focus.reached, isFalse);
  });

  testWidgets('meta diária configurada aparece em Tarefas e nas Métricas', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final settings = SettingsRepository(db.settingsDao);
        await settings.setString(DailyGoals.keyFocusMinutes, '60');
        await PomodoroRepository(db.pomodoroDao).logManualFocus(
          taskId: null,
          startedAt: DateTime(2026, 11, 23, 9),
          duration: const Duration(minutes: 30),
        );
      },
    );

    // Em Tarefas: faixa discreta mostra o foco do dia.
    expect(find.text('Foco hoje'), findsOneWidget);
    expect(find.text('30 min / 1 h'), findsOneWidget);

    // Nas Métricas, a meta vira a linha do gráfico da semana.
    await tester.tap(find.text('Métricas'));
    await settle(tester);

    expect(
      find.text('A linha é sua meta de 1 h por dia: batida em 0 de 1 dias.'),
      findsOneWidget,
    );
  });

  testWidgets('Ajustes permite configurar meta diária de foco', (tester) async {
    final db = await pumpApp(tester);

    await tester.tap(find.byTooltip('Abrir menu de navegação'));
    await settle(tester);
    await tester.tap(find.text('Ajustes'));
    await settle(tester);

    await tester.dragUntilVisible(
      find.text('Pomodoro').last,
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await settle(tester);
    await tester.tap(find.text('Pomodoro').last);
    await settle(tester);

    final goalTitle = find.text('Meta de foco por dia');
    await tester.dragUntilVisible(
      goalTitle,
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await settle(tester);

    final tile = find.ancestor(
      of: goalTitle,
      matching: find.byType(StepperRow),
    );
    await tester.tap(
      find.descendant(
        of: tile,
        matching: find.byTooltip('Aumentar: Meta de foco por dia'),
      ),
    );
    await settle(tester);

    final saved = await tester.runAsync(
      () =>
          SettingsRepository(db.settingsDao)
              .getString(DailyGoals.keyFocusMinutes),
    );
    expect(saved, '15');
  });
}
