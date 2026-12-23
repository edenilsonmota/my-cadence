import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../data/providers.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/tab_scaffold.dart';
import '../tasks/alarms.dart';
import '../tasks/daily_reminders.dart';
import '../tasks/daily_reminders_providers.dart';
import 'settings_providers.dart';

/// Ajustes → Lembretes: a hora das tarefas de dia inteiro e o resumo diário.
class ReminderSettingsPage extends ConsumerWidget {
  const ReminderSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hour = ref.watch(allDayHourProvider);
    final daily =
        ref.watch(dailyReminderSettingsProvider).value ??
        const DailyReminderSettings();
    final repo = ref.read(settingsRepositoryProvider);
    final scheduler = ref.read(alarmSchedulerProvider);

    Widget hourRow(String label, String key, int value) => StepperRow.number(
      label: label,
      value: value,
      min: 0,
      max: 23,
      format: (h) => '${two(h)}:00',
      onChanged: (v) => repo.setString(key, '$v'),
    );

    return ListPage(
      title: l10n.settingsReminders,
      children: [
        hourRow(l10n.settingsAllDayReminder, allDayReminderHourKey, hour),
        Padding(
          padding: EdgeInsets.symmetric(vertical: context.space.md),
          child: Text(
            l10n.settingsAllDayReminderHint(hour),
            style: context.text.bodyMedium!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
        ListPageTitle(l10n.settingsSummarySection),
        SwitchRow(
          label: l10n.settingsDailySummary,
          detail: daily.summaryEnabled
              ? l10n.settingsDailySummaryHint(daily.summaryHour)
              : l10n.settingsDailySummaryOffHint,
          value: daily.summaryEnabled,
          onChanged: (v) async {
            await repo.setString(DailyReminderSettings.keySummaryEnabled, '$v');
            if (v) await scheduler.requestPermission();
          },
        ),
        Dimmed(
          dimmed: !daily.summaryEnabled,
          child: hourRow(
            l10n.settingsHourLabel,
            DailyReminderSettings.keySummaryHour,
            daily.summaryHour,
          ),
        ),
      ],
    );
  }
}
