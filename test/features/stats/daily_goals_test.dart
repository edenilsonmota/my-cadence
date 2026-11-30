import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/db/enums.dart';
import 'package:my_cadence/data/repositories/pomodoro_repository.dart';
import 'package:my_cadence/data/repositories/settings_repository.dart';
import 'package:my_cadence/features/stats/daily_goals.dart';

import '../../helpers/pump_app.dart';

void main() {
  test('DailyGoals.fromMap lê e limita valores', () {
    expect(DailyGoals.fromMap(const {}).hasAny, isFalse);
    final g = DailyGoals.fromMap(const {
      DailyGoals.keyFocusMinutes: '60',
      DailyGoals.keyReviews: '25',
    });
    expect(g.focusMinutes, 60);
    expect(g.reviews, 25);
    expect(g.hasAny, isTrue);

    final clamped = DailyGoals.fromMap(const {
      DailyGoals.keyFocusMinutes: '-10',
      DailyGoals.keyReviews: '9999',
    });
    expect(clamped.focusMinutes, 0);
    expect(clamped.reviews, DailyGoals.maxReviews);
  });

  test('computeDailyGoalsProgress calcula progresso de foco e revisões', () {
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
    final logs = [
      for (var i = 0; i < 3; i++)
        ReviewLog(
          id: 'l$i',
          createdAt: today,
          updatedAt: today,
          dirty: true,
          cardId: 'c$i',
          rating: 3,
          reviewedAt: DateTime(2026, 11, 23, 11, i),
        ),
    ];

    final progress = computeDailyGoalsProgress(
      goals: const DailyGoals(focusMinutes: 60, reviews: 3),
      sessions: sessions,
      reviewLogs: logs,
      today: today,
      now: now,
    );
    expect(progress.focus.current, 30);
    expect(progress.focus.fraction, 0.5);
    expect(progress.focus.reached, isFalse);
    expect(progress.reviews.current, 3);
    expect(progress.reviews.fraction, 1.0);
    expect(progress.reviews.reached, isTrue);
  });

  testWidgets('meta diária configurada aparece em Hoje e nas Métricas', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final settings = SettingsRepository(db.settingsDao);
        await settings.setString(DailyGoals.keyFocusMinutes, '60');
        await settings.setString(DailyGoals.keyReviews, '10');
        await PomodoroRepository(db.pomodoroDao).logManualFocus(
          taskId: null,
          startedAt: DateTime(2026, 11, 23, 9),
          duration: const Duration(minutes: 30),
        );
      },
    );

    // Em Hoje: faixa discreta mostra foco e revisões do dia.
    expect(find.text('Foco hoje'), findsOneWidget);
    expect(find.text('30 min / 1 h 00 min'), findsOneWidget);
    expect(find.text('Revisões hoje'), findsOneWidget);
    expect(find.text('0 / 10'), findsOneWidget);

    // Abre o menu lateral → Métricas e confere a mesma faixa lá.
    await tester.tap(find.byTooltip('Abrir menu de navegação'));
    await settle(tester);
    await tester.tap(find.text('Métricas'));
    await settle(tester);

    expect(find.text('Foco hoje'), findsOneWidget);
    expect(find.text('30 min / 1 h 00 min'), findsOneWidget);
  });

  testWidgets('Ajustes permite configurar meta diária de foco', (tester) async {
    final db = await pumpApp(tester);

    await tester.tap(find.byTooltip('Abrir menu de navegação'));
    await settle(tester);
    await tester.tap(find.text('Ajustes'));
    await settle(tester);

    final goalTitle = find.text('Meta de foco (min/dia)');
    await tester.dragUntilVisible(
      goalTitle,
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await settle(tester);

    final tile = find.ancestor(of: goalTitle, matching: find.byType(ListTile));
    await tester.tap(
      find.descendant(of: tile, matching: find.byTooltip('Aumentar')),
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
