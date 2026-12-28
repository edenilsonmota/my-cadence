import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/nav_tabs_providers.dart';
import '../../app/platform/app_platform.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/google_calendar_icon.dart';
import '../../app/theme/theme_providers.dart';
import '../../data/providers.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/tab_scaffold.dart';
import '../google_calendar/google_calendar_providers.dart';
import '../pomodoro/pomodoro_controller.dart';
import '../pomodoro/pomodoro_logic.dart';
import '../sync/presentation/account_card.dart';
import '../sync/presentation/backup_actions.dart';
import '../tasks/alarm_diagnostics.dart';
import '../tasks/alarms.dart';
import '../tasks/daily_reminders.dart';
import '../tasks/daily_reminders_providers.dart';
import '../update/update_widgets.dart';
import 'settings_providers.dart';

/// Índice dos ajustes: cada linha mostra o valor atual e abre uma tela só
/// daquele assunto.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _pickLanguage(
    BuildContext context,
    WidgetRef ref,
    AppLocale current,
  ) async {
    final l10n = context.l10n;
    final repo = ref.read(settingsRepositoryProvider);
    final picked = await showModalBottomSheet<AppLocale>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            ctx.space.page,
            0,
            ctx.space.page,
            ctx.space.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.settingsLanguage, style: ctx.text.headlineSmall),
              SizedBox(height: ctx.space.sm),
              for (final option in AppLocale.values)
                ChoiceRow(
                  label: option.labelFor(l10n),
                  selected: option == current,
                  onTap: () => Navigator.of(ctx).pop(option),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || picked == current) return;
    await repo.setString(appLocaleSettingKey, picked.name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pomodoro =
        ref.watch(pomodoroSettingsProvider).value ?? const PomodoroSettings();
    final theme = ref.watch(themeSettingsProvider);
    final locale = ref.watch(appLocaleProvider);
    final daily =
        ref.watch(dailyReminderSettingsProvider).value ??
        const DailyReminderSettings();
    final diagnostics =
        ref.watch(alarmDiagnosticsProvider).value ?? AlarmDiagnostics.allGood;

    final google =
        ref.watch(googleCalendarProvider).value ?? const GoogleCalendarState();

    final platform = ref.watch(appPlatformProvider);
    return ListPage(
      title: l10n.navSettings,
      children: [
        const AccountCard(),
        SizedBox(height: context.space.sm),
        LinkRow(
          leading: const GoogleCalendarIcon(size: AppIconSize.standard),
          label: l10n.googleCalendarTitle,
          detail: google.enabled
              ? google.calendars.isEmpty
                    ? l10n.googleCalendarLoading
                    : l10n.googleCalendarShown(
                        google.calendars.where(google.shows).length,
                      )
              : l10n.googleCalendarOff,
          onTap: () => context.push(Routes.googleCalendar),
        ),
        ListPageTitle(l10n.settingsAppearance),
        LinkRow(
          icon: AppIcons.color,
          label: l10n.settingsThemeAndColor,
          detail:
              '${theme.mode.labelFor(l10n)} · ${theme.accent.labelFor(l10n)}',
          onTap: () => context.push(Routes.appearanceSettings),
        ),
        if (platform.has(PlatformFeature.navBar))
          LinkRow(
            icon: AppIcons.navBar,
            label: l10n.settingsNavBar,
            detail: ref
                .watch(navTabsProvider)
                .map((t) => t.labelFor(l10n))
                .join(' · '),
            onTap: () => context.push(Routes.navBarSettings),
          ),
        LinkRow(
          icon: AppIcons.language,
          label: l10n.settingsLanguage,
          detail: locale.labelFor(l10n),
          onTap: () => _pickLanguage(context, ref, locale),
        ),
        ListPageTitle(l10n.settingsFocusSection),
        LinkRow(
          icon: AppIcons.pomodoro,
          label: l10n.settingsPomodoro,
          detail: l10n.settingsPomodoroSummary(
            pomodoro.focusMinutes,
            pomodoro.shortBreakMinutes,
          ),
          onTap: () => context.push(Routes.pomodoroSettings),
        ),
        LinkRow(
          icon: AppIcons.notification,
          label: l10n.settingsReminders,
          detail: l10n.settingsRemindersSummary(
            ref.watch(allDayHourProvider),
            daily.summaryEnabled
                ? l10n.settingsSummaryAt(daily.summaryHour)
                : l10n.settingsSummaryOff,
          ),
          onTap: () => context.push(Routes.reminderSettings),
        ),
        if (platform.has(PlatformFeature.alarmDiagnostics))
          LinkRow(
            icon: AppIcons.diagnostics,
            iconColor: diagnostics.hasAnyIssue
                ? context.palette.warning.strong
                : null,
            label: l10n.settingsAlarmDiagnostics,
            detail: diagnostics.hasAnyIssue
                ? l10n.settingsAlarmDiagnosticsIssues(diagnostics.issueCount)
                : l10n.settingsAlarmDiagnosticsOk,
            onTap: () => context.push(Routes.alarmDiagnostics),
          ),
        ...platform.settingsRows(context),
        ListPageTitle(l10n.settingsBackup),
        LinkRow(
          icon: AppIcons.export,
          label: l10n.settingsExportJson,
          detail: l10n.settingsExportJsonHint,
          onTap: () => exportJsonFlow(context, ref),
        ),
        LinkRow(
          icon: AppIcons.import,
          label: l10n.settingsImportJson,
          detail: l10n.settingsImportJsonHint,
          onTap: () => importJsonFlow(context, ref),
        ),
        if (platform.has(PlatformFeature.updates)) ...[
          ListPageTitle(l10n.settingsUpdates),
          const UpdateTiles(),
        ],
      ],
    );
  }
}
