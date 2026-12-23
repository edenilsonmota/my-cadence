import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/l10n.dart';
import '../../app/platform/app_platform.dart';
import '../../data/providers.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/tab_scaffold.dart';
import '../pomodoro/pomodoro_controller.dart';
import '../pomodoro/pomodoro_logic.dart';
import '../stats/daily_goals.dart';
import '../stats/daily_goals_providers.dart';
import '../tasks/hub/hub_stats.dart' show formatDuration;

/// Ajustes → Pomodoro: durações, o que acontece no fim e a meta do dia.
class PomodoroSettingsPage extends ConsumerWidget {
  const PomodoroSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final s =
        ref.watch(pomodoroSettingsProvider).value ?? const PomodoroSettings();
    final goals = ref.watch(dailyGoalsProvider).value ?? const DailyGoals();
    final repo = ref.read(settingsRepositoryProvider);
    void save(String key, Object value) => repo.setString(key, '$value');

    Widget minutes(String label, String key, int value, {int step = 1}) =>
        StepperRow.number(
          label: label,
          value: value,
          min: 1,
          max: 180,
          step: step,
          format: l10n.settingsMinutes,
          onChanged: (v) => save(key, v),
        );

    return ListPage(
      title: l10n.settingsPomodoro,
      children: [
        minutes(
          l10n.settingsFocusMinutes,
          PomodoroSettings.keyFocus,
          s.focusMinutes,
          step: 5,
        ),
        minutes(
          l10n.settingsShortBreakMinutes,
          PomodoroSettings.keyShortBreak,
          s.shortBreakMinutes,
        ),
        minutes(
          l10n.settingsLongBreakMinutes,
          PomodoroSettings.keyLongBreak,
          s.longBreakMinutes,
          step: 5,
        ),
        StepperRow.number(
          label: l10n.settingsLongBreakEvery,
          value: s.longBreakEvery,
          min: 1,
          max: 12,
          format: l10n.settingsLongBreakEveryDetail,
          onChanged: (v) => save(PomodoroSettings.keyLongEvery, v),
        ),
        StepperRow.number(
          label: l10n.settingsDailyFocusGoal,
          value: goals.focusMinutes,
          min: 0,
          max: DailyGoals.maxFocusMinutes,
          step: 15,
          format: (v) => v == 0
              ? l10n.settingsDailyGoalOff
              : formatDuration(Duration(minutes: v)),
          onChanged: (v) => save(DailyGoals.keyFocusMinutes, v),
        ),
        ListPageTitle(l10n.settingsBehavior),
        SwitchRow(
          label: l10n.settingsAutoStartBreaks,
          detail: l10n.settingsAutoStartBreaksHint,
          value: s.autoStartBreaks,
          onChanged: (v) => save(PomodoroSettings.keyAutoBreaks, v),
        ),
        SwitchRow(
          label: l10n.settingsSoundOnEnd,
          value: s.sound,
          onChanged: (v) => save(PomodoroSettings.keySound, v),
        ),
        if (ref.watch(appPlatformProvider).has(PlatformFeature.handheld)) ...[
          SwitchRow(
            label: l10n.settingsVibrateOnEnd,
            value: s.vibrate,
            onChanged: (v) => save(PomodoroSettings.keyVibrate, v),
          ),
          SwitchRow(
            label: l10n.settingsKeepScreenOn,
            detail: l10n.settingsKeepScreenOnHint,
            value: s.keepScreenOn,
            onChanged: (v) => save(PomodoroSettings.keyScreenOn, v),
          ),
        ],
      ],
    );
  }
}
