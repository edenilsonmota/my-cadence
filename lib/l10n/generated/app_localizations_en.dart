// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'My Cadence';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navAgenda => 'Agenda';

  @override
  String get navPomodoro => 'Pomodoro';

  @override
  String get navStats => 'Stats';

  @override
  String get navSettings => 'Settings';

  @override
  String get navComponents => 'Components';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionCreate => 'Create';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionUndo => 'Undo';

  @override
  String get actionClose => 'Close';

  @override
  String get actionSearch => 'Search';

  @override
  String get actionComplete => 'Complete';

  @override
  String get actionReopen => 'Reopen';

  @override
  String get actionDismiss => 'Dismiss';

  @override
  String get actionDownload => 'Download';

  @override
  String get actionMoreOptions => 'More options';

  @override
  String get actionDecrease => 'Decrease';

  @override
  String get actionIncrease => 'Increase';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get themeAutomatic => 'Automatic';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsColor => 'Color';

  @override
  String get accentBlue => 'Ice blue';

  @override
  String get accentYellow => 'Gold';

  @override
  String get accentPink => 'Pink';

  @override
  String get accentViolet => 'Lavender';

  @override
  String get accentOrange => 'Coral';

  @override
  String get accentGreen => 'Mint';

  @override
  String get settingsLightsOut => 'Lights out (high contrast)';

  @override
  String get settingsLightsOutHintDark =>
      'Pure black (OLED) and high-contrast text in dark mode';

  @override
  String get settingsLightsOutHintLight =>
      'Used in dark or automatic mode (pure black and high contrast)';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageAutomatic => 'Automatic (device)';

  @override
  String get settingsNavBar => 'Navigation bar';

  @override
  String navBarPreviewDetail(int count, int max) {
    return '$count of $max tabs';
  }

  @override
  String get navBarHelper =>
      'The first tab opens with the app. Screens outside the bar stay available in the side menu.';

  @override
  String get navBarInBar => 'In bar';

  @override
  String get navBarInDrawer => 'In side menu';

  @override
  String get navBarInitialTab => 'Start tab';

  @override
  String navBarInitialTabMin(int min) {
    return 'Start tab · minimum $min tabs';
  }

  @override
  String navBarMinLimit(int min) {
    return 'Minimum $min tabs in bar';
  }

  @override
  String get navBarDrawerHint => 'Accessible from the side menu';

  @override
  String get navBarRestoreDefault => 'Restore default';

  @override
  String navBarDragSemantics(String label) {
    return 'Drag $label';
  }

  @override
  String get settingsPomodoro => 'Pomodoro';

  @override
  String get settingsFocusMinutes => 'Focus';

  @override
  String get settingsShortBreakMinutes => 'Short break';

  @override
  String get settingsLongBreakMinutes => 'Long break';

  @override
  String get settingsLongBreakEvery => 'Long break every';

  @override
  String settingsLongBreakEveryDetail(int count) {
    return '$count focus cycles';
  }

  @override
  String get settingsAutoStartBreaks => 'Auto-start breaks';

  @override
  String get settingsAutoStartBreaksHint =>
      'Automatically start the break when focus ends';

  @override
  String get settingsSoundOnEnd => 'Sound on finish';

  @override
  String get settingsVibrateOnEnd => 'Vibrate on finish';

  @override
  String get settingsKeepScreenOn => 'Keep screen awake';

  @override
  String get settingsKeepScreenOnHint => 'While the pomodoro screen is open';

  @override
  String get settingsAllDayReminder => 'All-day tasks';

  @override
  String settingsAllDayReminderHint(int hour) {
    return 'All-day tasks remind at $hour:00 (minus chosen lead time)';
  }

  @override
  String get settingsBackup => 'Backup';

  @override
  String get settingsExportJson => 'Export JSON';

  @override
  String get settingsExportJsonHint => 'All data in a single file';

  @override
  String get settingsImportJson => 'Import JSON';

  @override
  String get settingsImportJsonHint =>
      'Merge or replace with data from a backup';

  @override
  String get settingsUpdates => 'Updates';

  @override
  String updateVersion(String version) {
    return 'Version $version';
  }

  @override
  String get updateIdle => 'Tap to check for a new version';

  @override
  String get updateChecking => 'Checking…';

  @override
  String get updateUpToDate => 'You are on the latest version';

  @override
  String updateAvailable(String version) {
    return 'Version $version available';
  }

  @override
  String get updateError => 'Could not check. Try again.';

  @override
  String get todayOverdue => 'Overdue';

  @override
  String get todayUndated => 'No date';

  @override
  String get tasksLoadError => 'Could not load tasks.';

  @override
  String get tasksNew => 'New task';

  @override
  String get tasksCreate => 'Create task';

  @override
  String get tasksSearchHint => 'Search by title';

  @override
  String get tasksCloseSearch => 'Close search';

  @override
  String get tasksFilterAndSort => 'Filter and sort';

  @override
  String get tasksNoMatches => 'No tasks match these filters.';

  @override
  String get tasksClearFilters => 'Clear filters';

  @override
  String get taskKindSimple => 'Simple';

  @override
  String get taskKindStudy => 'Study';

  @override
  String get taskKindRoutine => 'Routine';

  @override
  String get taskKindEvent => 'Event';

  @override
  String get taskStatusTodo => 'To do';

  @override
  String get taskStatusDoing => 'In progress';

  @override
  String get taskStatusDone => 'Done';

  @override
  String get priorityNone => 'None';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityHigh => 'High';

  @override
  String get reminderModeNotification => 'Notification';

  @override
  String get reminderModeAlarm => 'Alarm';

  @override
  String get reminderModeNotificationHint =>
      'A quiet alert with the normal sound.';

  @override
  String get reminderModeAlarmHint =>
      'On the phone, it rings like an alarm clock: loud and nonstop until you respond. You can snooze it.';

  @override
  String get reminderFullScreenBanner =>
      'To appear on the lock screen, allow full-screen notifications in Android settings.';

  @override
  String get reminderAllowFullScreen => 'Allow full screen';

  @override
  String get fieldTitle => 'Title';

  @override
  String get fieldNotes => 'Notes';

  @override
  String get fieldPriority => 'Priority';

  @override
  String get fieldAllDay => 'All day';

  @override
  String get fieldStart => 'Start';

  @override
  String get fieldDue => 'Due';

  @override
  String get fieldNoDate => 'No date';

  @override
  String get fieldRepeat => 'Repeat';

  @override
  String get repeatNo => 'No repeat';

  @override
  String get repeatDaily => 'Every day';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatEvery => 'Every';

  @override
  String get fieldAlarm => 'Alarm';

  @override
  String get fieldReminder => 'Reminder';

  @override
  String get reminderNone => 'None';

  @override
  String get reminderAtTime => 'At time';

  @override
  String get reminder5Min => '5 min before';

  @override
  String get reminder10Min => '10 min before';

  @override
  String get reminder15Min => '15 min before';

  @override
  String get reminder30Min => '30 min before';

  @override
  String get reminder1Hour => '1 hour before';

  @override
  String get reminder1Day => '1 day before';

  @override
  String get fieldTags => 'Tags';

  @override
  String get tagNew => 'New tag';

  @override
  String get fieldIconAndColor => 'Icon and color';

  @override
  String get quickDateToday => 'Today';

  @override
  String get quickDateTomorrow => 'Tomorrow';

  @override
  String get quickDateNextWeek => 'In a week';

  @override
  String get pomodoroFocus => 'Focus';

  @override
  String get pomodoroShortBreak => 'Short break';

  @override
  String get pomodoroLongBreak => 'Long break';

  @override
  String get pomodoroStart => 'Start';

  @override
  String get pomodoroPause => 'Pause';

  @override
  String get pomodoroResume => 'Resume';

  @override
  String get pomodoroStop => 'Stop';

  @override
  String get pomodoroNoTask => 'No task';

  @override
  String get pomodoroPickTask => 'Focus task';

  @override
  String get pomodoroPausedSuffix => 'paused';

  @override
  String get pomodoroFocusDone => 'Focus complete!';

  @override
  String get pomodoroFocusDoneShort => 'Focus complete';

  @override
  String pomodoroBreakDone(String kind) {
    return '$kind finished';
  }

  @override
  String pomodoroNextRunning(String kind) {
    return '$kind running';
  }

  @override
  String pomodoroNextLabel(String kind) {
    return 'Next: $kind';
  }

  @override
  String pomodoroStartNext(String kind) {
    return 'Start $kind';
  }

  @override
  String pomodoroCompleteTask(String title) {
    return 'Complete \"$title\"';
  }

  @override
  String get pomodoroCycleProgress => 'Cycle progress';

  @override
  String get agendaGoToday => 'Go to today';

  @override
  String get agendaGoToDate => 'Go to date';

  @override
  String get agendaDay => 'Day';

  @override
  String get agendaWeek => 'Week';

  @override
  String get agendaMonth => 'Month';

  @override
  String get agendaCompletedPomodoros => 'Completed pomodoros';

  @override
  String get reviewNameLabel => 'Name';

  @override
  String get statsStartFocus => 'Start focus';

  @override
  String get statsNoFocusGroup => 'No focus in this period.';

  @override
  String get accountTooltip => 'Account and sync';

  @override
  String get accountSyncing => 'Syncing';

  @override
  String get accountOffline => 'Offline: will sync later';

  @override
  String get accountPending => 'Changes pending sync';

  @override
  String get accountError => 'Sync error';

  @override
  String get accountSynced => 'Synced';

  @override
  String get actionClear => 'Clear';

  @override
  String get actionBack => 'Back';

  @override
  String get actionAdd => 'Add';

  @override
  String get actionRename => 'Rename';

  @override
  String get actionDrag => 'Drag';

  @override
  String get tasksEmptyCreated => 'No tasks created yet.';

  @override
  String get tasksExpandSubtasks => 'Show subtasks';

  @override
  String get tasksCollapseSubtasks => 'Collapse subtasks';

  @override
  String get tasksSortBy => 'Sort by';

  @override
  String get tasksSortManual => 'Manual';

  @override
  String get tasksSortDue => 'Due date';

  @override
  String get tasksSortPriority => 'Priority';

  @override
  String get tasksSortNewest => 'Newest';

  @override
  String get tasksSortTitle => 'Title';

  @override
  String get taskLoadOneError => 'Could not load task.';

  @override
  String get taskNotFound => 'Task not found.';

  @override
  String get taskSingular => 'Task';

  @override
  String get subtaskSingular => 'Subtask';

  @override
  String subtaskOf(String title) {
    return 'Subtask of $title';
  }

  @override
  String get taskChangeStatus => 'Change status';

  @override
  String get fieldRecurrence => 'Repeat';

  @override
  String get subtasksSection => 'Subtasks';

  @override
  String get subtasksAddHint => 'Add subtask';

  @override
  String get routineHistory => 'History';

  @override
  String get routineNotCompletedYet => 'Not completed yet';

  @override
  String routineStreakDays(int count, String unit) {
    return '$count $unit';
  }

  @override
  String get routineDaySingular => 'day in a row';

  @override
  String get routineDayPlural => 'days in a row';

  @override
  String get routineTimeSingular => 'time in a row';

  @override
  String get routineTimePlural => 'times in a row';

  @override
  String get routineEnded => 'Routine ended: that was the last occurrence.';

  @override
  String routineNext(String when) {
    return 'Routine completed. Next: $when.';
  }

  @override
  String taskDeleted(String title) {
    return '\"$title\" deleted';
  }

  @override
  String taskDeletedWithSubtasks(String title, int count) {
    return '\"$title\" and $count subtask(s) deleted';
  }

  @override
  String reminderMinutesBefore(int minutes) {
    return '$minutes min before';
  }

  @override
  String hubFocusSessions(int count, String unit) {
    return '$count focus $unit (includes subtasks)';
  }

  @override
  String get unitSession => 'session';

  @override
  String get unitSessions => 'sessions';

  @override
  String agendaNextTaskIn(String wait) {
    return 'Next task in $wait';
  }

  @override
  String get agendaSearchTask => 'Search task';

  @override
  String get agendaNoDatedTasks => 'No dated tasks found.';

  @override
  String get agendaAllDayShort => 'no\ntime';

  @override
  String get agendaRoutineRescheduled =>
      'Routine rescheduled (all occurrences).';

  @override
  String get statsDeletedTask => 'Deleted task';

  @override
  String get statsNoTag => 'No tag';

  @override
  String get statsDeletedTag => 'Deleted tag';

  @override
  String get settingsAlarmDiagnostics => 'Alarm diagnostics';

  @override
  String get settingsAlarmDiagnosticsOk => 'All set to ring';

  @override
  String settingsAlarmDiagnosticsIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count settings need attention',
      one: '1 setting needs attention',
    );
    return '$_temp0';
  }

  @override
  String get diagnosticsRefresh => 'Check again';

  @override
  String get diagnosticsOpenSettings => 'Open';

  @override
  String get diagnosticsSummaryOk =>
      'Your device is ready to deliver reminders and alarms on time.';

  @override
  String get diagnosticsSummaryIssues =>
      'Some Android settings may block or delay your reminders.';

  @override
  String get diagNotificationsTitle => 'App notifications';

  @override
  String get diagNotificationsOk => 'Allowed by Android.';

  @override
  String get diagNotificationsOff =>
      'Turned off — no reminders or alarms will show up.';

  @override
  String get diagRemindersChannelTitle => 'Reminders channel';

  @override
  String get diagRemindersChannelOk => 'Sound and alerts enabled.';

  @override
  String get diagRemindersChannelMuted =>
      'This channel is muted — standard reminders will not alert.';

  @override
  String get diagAlarmsChannelTitle => 'Alarms channel';

  @override
  String get diagAlarmsChannelOk => 'Alarm channel enabled.';

  @override
  String get diagAlarmsChannelMuted =>
      'This channel is muted — tasks in Alarm mode will not ring.';

  @override
  String get diagExactAlarmsTitle => 'Exact alarms';

  @override
  String get diagExactAlarmsOk => 'The app can schedule to the exact minute.';

  @override
  String get diagExactAlarmsDenied =>
      'Denied — reminders may be delayed or missed.';

  @override
  String get diagFullScreenTitle => 'Full-screen alarms';

  @override
  String get diagFullScreenOk => 'Can appear over the lock screen.';

  @override
  String get diagFullScreenDenied =>
      'Not allowed — alarms may not show over the lock screen.';

  @override
  String get diagBatteryTitle => 'Battery optimization';

  @override
  String get diagBatteryOk => 'Unrestricted in the background.';

  @override
  String get diagBatteryRestricted =>
      'Restricted — devices (e.g., Samsung sleeping apps) may delay alarms.';

  @override
  String get formDiagnosticsWarning =>
      'This reminder may not ring: check notification and alarm permissions.';

  @override
  String get formDiagnosticsAction => 'View diagnostics';

  @override
  String get actionSnooze => 'Snooze';

  @override
  String get snooze10Min => '10 min';

  @override
  String get snooze1Hour => '1 h';

  @override
  String snoozeTomorrowMorning(String time) {
    return 'Tomorrow morning ($time)';
  }

  @override
  String snoozedUntil(String when) {
    return 'Reminder snoozed until $when.';
  }

  @override
  String get settingsDailySummary => 'Notify every day';

  @override
  String settingsDailySummaryHint(int hour) {
    return 'Notifies about today\'s and overdue tasks at $hour:00';
  }

  @override
  String get settingsDailySummaryOffHint =>
      'Get a daily summary of pending tasks';

  @override
  String get settingsHourLabel => 'Time';

  @override
  String get fieldReminders => 'Reminders';

  @override
  String get fieldNagIfOverdue => 'Keep reminding if overdue';

  @override
  String nagHubDetail(int minutes, int max) {
    return 'Every $minutes min (up to $max×)';
  }

  @override
  String get actionImport => 'Import';

  @override
  String get cardFront => 'Front';

  @override
  String get cardBack => 'Back';

  @override
  String get syncCloudHasData => 'There is already data in the cloud';

  @override
  String get syncCloudHasDataOtherAccount =>
      'The new account has a different Google Drive with My Cadence data. What should happen to the data on this device?';

  @override
  String get syncCloudHasDataThisAccount =>
      'This account already has My Cadence data. What should happen to the data on this device?';

  @override
  String get syncUseCloudOnly => 'Use only the cloud data';

  @override
  String get syncMerge => 'Merge';

  @override
  String get syncCloudLoaded =>
      'Cloud data loaded. A copy of the previous data was saved.';

  @override
  String get backupRestoreCopy => 'Restore copy';

  @override
  String get backupDailyCopyHint => 'The app keeps one copy per day';

  @override
  String get syncWithDrive => 'Sync with Google Drive';

  @override
  String get syncDriveExplain =>
      'Your data stays in a private app folder in your Google Drive, using your own storage. Only this app can see that folder.';

  @override
  String get syncConnectGoogle => 'Connect with Google';

  @override
  String get syncNotConfigured =>
      'Google sign-in is not configured in this app yet.';

  @override
  String get syncStatusSyncing => 'Syncing…';

  @override
  String get syncStatusOffline => 'Offline. Will sync when back online.';

  @override
  String get syncStatusPending => 'Changes to sync';

  @override
  String get syncStatusError => 'Sync error';

  @override
  String syncStatusSyncedAgo(String ago) {
    return 'Synced $ago';
  }

  @override
  String get syncStatusNever => 'Not synced yet';

  @override
  String get syncAgoNow => 'just now';

  @override
  String syncAgoMinutes(int count) {
    return '$count min ago';
  }

  @override
  String syncAgoHours(int count) {
    return '$count h ago';
  }

  @override
  String syncAgoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get syncSignInAgain => 'Sign in again';

  @override
  String get syncUseCloudData => 'Use the cloud data';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncAuto => 'Automatic sync';

  @override
  String get syncAutoHint =>
      'On open, when returning to the app and after changes';

  @override
  String get syncSwitchAccount => 'Switch account';

  @override
  String get syncDisconnect => 'Disconnect';

  @override
  String get syncDisconnected =>
      'Disconnected. Your data stays on this device.';

  @override
  String get syncDeviceName => 'Name of this device';

  @override
  String get syncLog => 'Sync log';

  @override
  String get syncLogEmpty => 'No syncs yet.';

  @override
  String get backupExported => 'Backup exported.';

  @override
  String get backupNoCopies => 'No saved copies yet.';

  @override
  String get backupReplaceAllQuestion => 'Replace everything?';

  @override
  String get backupReplaceWarning =>
      'The data on this device will be replaced by the file. A copy of the current data is saved in the app first.';

  @override
  String get backupReplace => 'Replace';

  @override
  String get backupReplaced =>
      'Data replaced. A copy of the previous data was saved.';

  @override
  String get backupNothingNew => 'Nothing new in the file.';

  @override
  String backupMerged(int inserted, int updated, int deleted) {
    return 'Backup merged: $inserted new, $updated updated, $deleted deleted.';
  }

  @override
  String get backupImportTitle => 'Import backup';

  @override
  String backupFrom(String when) {
    return 'From $when';
  }

  @override
  String countTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String get backupMerge => 'Merge';

  @override
  String get backupMergeHint =>
      'Combines with the data on this device. Nothing is deleted.';

  @override
  String get backupReplaceAll => 'Replace everything';

  @override
  String get backupReplaceAllHint =>
      'Replaces the data on this device with the file.';

  @override
  String get pickerIcon => 'Icon';

  @override
  String get pickerColor => 'Color';

  @override
  String get pickerUseDefault => 'Use default';

  @override
  String get pickerColorSection => 'Color';

  @override
  String get pickerSearchIcon => 'Search icon';

  @override
  String get actionApply => 'Apply';

  @override
  String timelineFocus(String range) {
    return 'Focus $range';
  }

  @override
  String get fieldWhen => 'When';

  @override
  String get repeatStarts => 'Starts';

  @override
  String get repeatEnds => 'Ends';

  @override
  String get remindersNeedDate => 'Pick a day in When to get alerts.';

  @override
  String reminderOnTheDay(int hour) {
    return 'On the day, at $hour:00';
  }

  @override
  String reminderDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String reminderWeeksBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks before',
      one: '1 week before',
    );
    return '$_temp0';
  }

  @override
  String remindersPreview(String when) {
    return 'Alerts: $when.';
  }

  @override
  String remindersPreviewFirst(String when) {
    return 'First time: $when.';
  }

  @override
  String get manualTimeLog => 'Log time';

  @override
  String get manualTimeTitle => 'Log time spent';

  @override
  String get manualTimeHint =>
      'For when you worked without the pomodoro. It counts toward focus time and stats, but not as a completed pomodoro.';

  @override
  String get manualTimeHours => 'Hours';

  @override
  String get manualTimeMinutes => 'Minutes';

  @override
  String get manualTimeDay => 'Day';

  @override
  String get manualTimeStart => 'Started at';

  @override
  String manualTimeSaved(String duration) {
    return '$duration logged.';
  }

  @override
  String get manualTimeEntries => 'Manual entries';

  @override
  String get manualTimeDelete => 'Delete entry';

  @override
  String get taskStatusPaused => 'Paused';

  @override
  String get rescheduleAction => 'Reschedule';

  @override
  String get rescheduleChoose => 'Pick a date';

  @override
  String rescheduledTo(String date) {
    return 'Rescheduled to $date.';
  }

  @override
  String get rescheduleResumesHint =>
      'Rescheduling also resumes the paused task.';

  @override
  String get pausedBanner =>
      'Paused: it won\'t show in Today, overdue or reminders until resumed.';

  @override
  String get actionResume => 'Resume';

  @override
  String get fieldEstimatedTime => 'Expected time';

  @override
  String get quickAddHint => 'What needs doing?';

  @override
  String get searchAllTooltip => 'Search tasks';

  @override
  String get searchHint => 'Search tasks';

  @override
  String get searchIntro =>
      'Type at least 2 letters. The search looks at task titles and notes.';

  @override
  String get searchNoResults => 'Nothing found.';

  @override
  String get searchClear => 'Clear';

  @override
  String get weekReviewTitle => 'Weekly review';

  @override
  String get weekPrevious => 'Previous week';

  @override
  String get weekNext => 'Next week';

  @override
  String get weekCompleted => 'Completed';

  @override
  String get weekRoutines => 'Routines done';

  @override
  String get weekFocus => 'Focus';

  @override
  String get weekByTag => 'Time by tag';

  @override
  String get weekNoFocus => 'No focus time this week.';

  @override
  String get weekOverdue => 'Left behind';

  @override
  String get weekNoOverdue => 'Nothing overdue. Nice!';

  @override
  String get weekAllToToday => 'All to today';

  @override
  String weekMovedToToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks moved to today.',
      one: '1 task moved to today.',
    );
    return '$_temp0';
  }

  @override
  String get weekNoCompleted => 'No task completed this week.';

  @override
  String get templateSave => 'Save as template';

  @override
  String get templateName => 'Template name';

  @override
  String templateSaved(String name) {
    return 'Template \"$name\" saved.';
  }

  @override
  String get templateUse => 'Template';

  @override
  String get templatePickTitle => 'Create from a template';

  @override
  String get templatePickHint =>
      'The task gets the template\'s tags, look, estimate, reminders and subtasks; then pick the dates.';

  @override
  String get templateDelete => 'Delete template';

  @override
  String templateSubtasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subtasks',
      one: '1 subtask',
      zero: 'no subtasks',
    );
    return '$_temp0';
  }

  @override
  String get weekReviewShort => 'Week';

  @override
  String get navTags => 'Tags';

  @override
  String get tagEdit => 'Edit tag';

  @override
  String get tagOptions => 'Tag options';

  @override
  String get tagDuplicateError => 'A tag with this name already exists.';

  @override
  String get tagsEmpty => 'No tags created yet.';

  @override
  String get tagsLoadError => 'Couldn\'t load tags.';

  @override
  String tagTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
      zero: 'No tasks',
    );
    return '$_temp0';
  }

  @override
  String tagDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get tagDeleteUnusedMessage => 'No tasks use this tag.';

  @override
  String tagDeleteUsedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This tag is on $count tasks; they will lose the tag.',
      one: 'This tag is on 1 task; it will lose the tag.',
    );
    return '$_temp0';
  }

  @override
  String tagDeleted(String name) {
    return 'Tag \"$name\" deleted.';
  }

  @override
  String get tagViewTasks => 'View tasks';

  @override
  String get navTrash => 'Trash';

  @override
  String get trashHint => 'Deleted items stay here so you can restore them.';

  @override
  String get trashEmpty => 'Trash is empty.';

  @override
  String get trashFilterAll => 'All';

  @override
  String get trashKindTask => 'Task';

  @override
  String get trashKindTag => 'Tag';

  @override
  String get trashRestore => 'Restore';

  @override
  String trashRestored(String title) {
    return '\"$title\" restored.';
  }

  @override
  String get repeatSkipMissed => 'Skip missed days';

  @override
  String get repeatSkipMissedHint => 'Overdue tasks do not pile up';

  @override
  String routineMissedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count missed',
      one: '1 missed',
    );
    return '$_temp0';
  }

  @override
  String get routineMarkAsDone => 'Mark as completed';

  @override
  String get routineMissedDialogTitle => 'Missed occurrence';

  @override
  String routineMissedDialogBody(String title) {
    return '\"$title\" wasn\'t completed on this day. You can mark it as completed or open the task.';
  }

  @override
  String get routineOpenTask => 'Open task';

  @override
  String routineDoneCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completed',
      one: '1 completed',
    );
    return '$_temp0';
  }

  @override
  String get routineHistorySearchHint => 'Search by day (e.g. 11/26 or Thu)';

  @override
  String get routineHistoryPickDate => 'Filter by date';

  @override
  String routineHistoryFilterAll(int count) {
    return 'All ($count)';
  }

  @override
  String routineHistoryFilterDone(int count) {
    return 'Completed ($count)';
  }

  @override
  String routineHistoryFilterMissed(int count) {
    return 'Missed ($count)';
  }

  @override
  String get routineHistoryEmpty => 'No occurrences logged yet.';

  @override
  String get routineHistoryNoMatches => 'No days match this filter.';

  @override
  String get routineStatusDone => 'Completed';

  @override
  String get routineStatusMissed => 'Not completed';

  @override
  String get routineMarkAsMissed => 'Mark as not completed';

  @override
  String get shareReceiveTitle => 'Save to Cadence';

  @override
  String get shareSavedTask => 'Task saved.';

  @override
  String get settingsDailyFocusGoal => 'Daily focus goal';

  @override
  String get settingsDailyGoalOff => 'Off';

  @override
  String get dailyGoalFocusToday => 'Focus today';

  @override
  String countTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tags',
      one: '1 tag',
    );
    return '$_temp0';
  }

  @override
  String get notesHint => 'Notes or links';

  @override
  String get fieldRemind => 'Remind';

  @override
  String get actionDone => 'Done';

  @override
  String get actionChoose => 'Choose';

  @override
  String get whenNextMonday => 'Next Monday';

  @override
  String get whenOtherDate => 'Other date';

  @override
  String get allDayHint => 'No set time';

  @override
  String get whenNoEnd => 'No end';

  @override
  String get whenSpanStart => 'Starts on another day';

  @override
  String get whenNoDateSentence => 'Stays undated in the task list.';

  @override
  String whenAllDaySentence(String when) {
    return '$when, all day.';
  }

  @override
  String whenAtSentence(String when, String time) {
    return '$when at $time.';
  }

  @override
  String get repeatWorkdays => 'Weekdays';

  @override
  String repeatEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String get repeatHasEnd => 'Has an end date';

  @override
  String get repeatEndsOff => 'Repeats until you stop it';

  @override
  String repeatEndsOn(String date) {
    return 'Ends on $date';
  }

  @override
  String get repeatOnce => 'Happens only once.';

  @override
  String repeatUpcoming(String dates) {
    return 'Upcoming: $dates.';
  }

  @override
  String repeatUpcomingAt(String dates, String time) {
    return 'Upcoming: $dates, at $time.';
  }

  @override
  String get remindAgainEvery => 'If I do not finish, alert again every';

  @override
  String get remindAgainNo => 'No';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String get reminderSameDay => 'On the day';

  @override
  String get remindersNone => 'No alert';

  @override
  String get remindersNoneSentence => 'No alerts for this task.';

  @override
  String remindersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alerts',
      one: '1 alert',
    );
    return '$_temp0';
  }

  @override
  String get tagsNoneSelected => 'None';

  @override
  String get estimateOther => 'Other time';

  @override
  String get statsPeriodWeek => 'Week';

  @override
  String get statsPeriodMonth => 'Month';

  @override
  String get statsPeriodHalfYear => '6 months';

  @override
  String get statsFocusWeek => 'Focus this week';

  @override
  String get statsFocusMonth => 'Focus this month';

  @override
  String get statsFocusHalfYear => 'Focus in the last 6 months';

  @override
  String get statsPreviousWeek => 'last week';

  @override
  String get statsPreviousMonth => 'last month';

  @override
  String get statsPreviousHalfYear => 'the 6 months before';

  @override
  String statsGoalLine(String goal, int done, int days) {
    return 'The line is your goal of $goal a day: met on $done of $days days.';
  }

  @override
  String get statsWhereTime => 'Where the time went';

  @override
  String get statsByTask => 'By task';

  @override
  String get statsByTag => 'By tag';

  @override
  String get statsOthers => 'Others';

  @override
  String get statsRoutines => 'Routines';

  @override
  String statsRoutineOf(int done, int total) {
    return '$done of $total';
  }

  @override
  String get statsRoutineLegend =>
      'Filled is done, red is missed, outlined is still to come.';

  @override
  String get statsNoRoutines => 'No routines in this period.';

  @override
  String get statsPlannedDone => 'Planned and actual';

  @override
  String statsTook(String done, String planned) {
    return 'took $done, planned $planned';
  }

  @override
  String get statsPlannedLegend => 'The mark shows the planned time.';

  @override
  String get statsNoPlanned =>
      'No task with planned time had focus in this period.';

  @override
  String todayProgress(int done, int total, int left) {
    return '$done of $total done, $left to go';
  }

  @override
  String get todayAllDone => 'All done for today';

  @override
  String get tasksOpen => 'Open';

  @override
  String get tasksDone => 'Done';

  @override
  String get tasksUpcoming => 'Coming up';

  @override
  String get tasksPausedGroup => 'Paused';

  @override
  String get tasksNoRoutines => 'No routines yet.';

  @override
  String get tasksNoneDone => 'No completed tasks yet.';

  @override
  String taskSubtasksOf(int done, int total) {
    return '$done of $total subtasks';
  }

  @override
  String taskExpected(String time) {
    return '$time planned';
  }

  @override
  String taskPriorityMeta(String label) {
    return '$label priority';
  }

  @override
  String pomodoroFocusOf(int n, int total) {
    return 'Focus $n of $total';
  }

  @override
  String pomodoroEndsAt(String time) {
    return 'ends at $time';
  }

  @override
  String pomodoroSkipTo(String kind) {
    return 'Skip to $kind';
  }

  @override
  String taskFocused(String time) {
    return '$time focused';
  }

  @override
  String taskUntil(String time) {
    return 'until $time';
  }

  @override
  String whenFromToSentence(String when, String from, String to) {
    return '$when, $from to $to.';
  }

  @override
  String get settingsThemeAndColor => 'Theme and color';

  @override
  String settingsMinutes(int count) {
    return '$count min';
  }

  @override
  String get settingsFocusSection => 'Tasks and focus';

  @override
  String settingsPomodoroSummary(int focus, int pause) {
    return '$focus min focus, $pause min break';
  }

  @override
  String get settingsReminders => 'Reminders';

  @override
  String settingsRemindersSummary(int hour, String summary) {
    return 'All-day at $hour:00, daily summary $summary';
  }

  @override
  String settingsSummaryAt(int hour) {
    return 'at $hour:00';
  }

  @override
  String get settingsSummaryOff => 'off';

  @override
  String get accountConnect => 'Connect account';

  @override
  String get accountConnectHint => 'Your data is only on this device';

  @override
  String get syncDeviceSection => 'This device';

  @override
  String get settingsBehavior => 'Behavior';

  @override
  String get insightTitleWeek => 'Your week so far';

  @override
  String get insightTitleMonth => 'Your month so far';

  @override
  String get insightTitleHalfYear => 'Your last 6 months';

  @override
  String get insightMore => 'Tell me more';

  @override
  String get insightWeek => 'the week';

  @override
  String get insightMonth => 'the month';

  @override
  String insightFocusUpA(String total, String diff, String period) {
    return 'You focused $total, $diff more than $period so far.';
  }

  @override
  String insightFocusUpB(String total, String diff, String period) {
    return 'Good pace: $total of focus, $diff more than $period so far.';
  }

  @override
  String insightFocusDownA(String total, String diff, String period) {
    return 'You focused $total, $diff less than $period so far.';
  }

  @override
  String insightFocusDownB(String total, String diff, String period) {
    return 'A bit lighter: $total of focus, $diff less than $period so far.';
  }

  @override
  String insightFocusSame(String total, String period) {
    return 'You focused $total, about the same as $period so far.';
  }

  @override
  String insightFocusOnly(String total) {
    return 'You focused $total so far.';
  }

  @override
  String insightDoneOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You completed $count tasks.',
      one: 'You completed 1 task.',
    );
    return '$_temp0';
  }

  @override
  String insightDoneUp(int count, int diff, String period) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You completed $count tasks',
      one: 'You completed 1 task',
    );
    return '$_temp0, $diff more than $period so far.';
  }

  @override
  String insightDoneDown(int count, int diff, String period) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You completed $count tasks',
      one: 'You completed 1 task',
    );
    return '$_temp0, $diff fewer than $period so far.';
  }

  @override
  String get insightEmpty =>
      'There is not much to tell yet. Start a focus session or complete a task and I will show what changed.';

  @override
  String insightLeadA(String tag, String time) {
    return '$tag took the most time: $time.';
  }

  @override
  String insightLeadB(String tag, String time) {
    return '$tag came first, with $time.';
  }

  @override
  String insightLeadChanged(String tag, String other, String time) {
    return '$tag overtook $other and now leads, with $time.';
  }

  @override
  String insightTagUp(String tag, String diff, String period) {
    return '$tag got $diff more than $period.';
  }

  @override
  String insightTagDown(String tag, String before, String time) {
    return '$tag dropped from $before to $time.';
  }

  @override
  String insightTagGone(String tag, String before, String period) {
    return '$tag had $before $period and nothing yet.';
  }

  @override
  String insightProjection(
    String span,
    String time,
    String before,
    String period,
  ) {
    return 'At this pace, $span will end at about $time, against $before $period.';
  }

  @override
  String insightGoalLeft(String time) {
    return '$time left to reach today\'s goal.';
  }

  @override
  String get insightGoalDone => 'Today\'s goal is already met.';

  @override
  String insightEstimateOver(int percent) {
    return 'Your tasks take $percent% longer than planned. It is worth planning more time.';
  }

  @override
  String insightEstimateOverTag(String tag, int percent) {
    return 'In $tag, tasks take $percent% longer than planned. It is worth planning more time.';
  }

  @override
  String insightEstimateUnder(int percent) {
    return 'Your tasks take $percent% less than planned. You can plan less time.';
  }

  @override
  String insightEstimateUnderTag(String tag, int percent) {
    return 'In $tag, tasks take $percent% less than planned. You can plan less time.';
  }

  @override
  String insightRoutinePerfect(String task, int count) {
    return '$task is on track: $count of $count.';
  }

  @override
  String insightRoutineMissed(String task, int missed, int total) {
    return '$task was missed on $missed of $total days.';
  }

  @override
  String insightRoutineWeekday(String task, String weekday) {
    return 'The hardest day for $task is $weekday.';
  }

  @override
  String insightDayPart(String part, int percent) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'morning': 'in the morning',
      'afternoon': 'in the afternoon',
      'other': 'at night',
    });
    return 'Your focus happens mostly $_temp0: $percent% of the time.';
  }

  @override
  String insightOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks are more than a week overdue.',
      one: '1 task is more than a week overdue.',
    );
    return '$_temp0';
  }

  @override
  String get settingsSummarySection => 'Daily summary';

  @override
  String syncStatusReceivedAgo(String ago) {
    return 'Received $ago · receiving only';
  }

  @override
  String get syncSend => 'Send changes from this computer';

  @override
  String get syncSendHint =>
      'When off, this computer only receives: nothing in the cloud changes from here';

  @override
  String get syncOpenBrowserAgain => 'Open the browser again';

  @override
  String get syncFinishInBrowser =>
      'Finish signing in on the browser, then come back here.';

  @override
  String get desktopSection => 'On this computer';

  @override
  String get desktopKeepInTray => 'Keep in the system tray when closed';

  @override
  String get desktopKeepInTrayHint =>
      'Closing the window only hides it: Pomodoro and reminders keep going';

  @override
  String get desktopReminders => 'Task reminders';

  @override
  String get desktopRemindersHint =>
      'Turn off if your phone already reminds you';

  @override
  String get desktopOpen => 'Open Cadence';

  @override
  String get desktopQuit => 'Quit';

  @override
  String get desktopSnooze10 => 'Snooze 10 min';

  @override
  String trayRunning(String kind, int minutes) {
    return '$kind · $minutes min left';
  }

  @override
  String trayStart(String kind) {
    return 'Start $kind';
  }

  @override
  String get trayNoTasks => 'Nothing left for today';

  @override
  String trayTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open tasks today',
      one: '1 open task today',
    );
    return '$_temp0';
  }

  @override
  String hubFocusOf(String estimated) {
    return 'of $estimated planned';
  }

  @override
  String hubRoutineDone(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get insightBehindTitle => 'What fell behind';

  @override
  String insightMissedTotal(int missed, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      missed,
      locale: localeName,
      other: '$missed of $total planned tasks so far were left undone.',
      one: '1 of $total planned tasks so far was left undone.',
    );
    return '$_temp0';
  }

  @override
  String insightMissedTasks(String names) {
    return 'Past their day: $names.';
  }

  @override
  String insightMissedTasksMore(String names, int count) {
    return 'Past their day: $names and $count more.';
  }

  @override
  String get statsFocus => 'Focus';

  @override
  String get statsDone => 'Done';

  @override
  String get statsNotDone => 'Not done';

  @override
  String get statsNoFocus => 'No focus logged in this period.';

  @override
  String manualTimeAlready(String time) {
    return 'already logged, at $time';
  }

  @override
  String insightMissedTags(String tags) {
    return 'You left tasks undone in $tags.';
  }

  @override
  String remindSentence(String what) {
    return 'Reminder: $what.';
  }

  @override
  String get googleCalendarTitle => 'Sync Google Calendar';

  @override
  String get googleCalendarOff => 'Off';

  @override
  String googleCalendarShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count calendars shown',
      one: '1 calendar shown',
      zero: 'No calendars shown',
    );
    return '$_temp0';
  }

  @override
  String get googleCalendarSwitchHint =>
      'Shows your Google events in the Agenda';

  @override
  String get googleCalendarNotice =>
      'View only. Nothing is created, changed or deleted in your Google Calendar, and your tasks are not sent there.';

  @override
  String get googleCalendarNeedsAccount =>
      'Connect your Google account to turn this on.';

  @override
  String get googleCalendarCalendars => 'Calendars shown';

  @override
  String googleCalendarUpdated(String when) {
    return 'Updated: $when';
  }

  @override
  String get googleCalendarLoading => 'Loading events…';

  @override
  String get googleCalendarWaiting =>
      'Allow access in the Google window that opened.';

  @override
  String get googleCalendarRefresh => 'Update now';

  @override
  String get googleCalendarAuthorize => 'Allow again';

  @override
  String get googleCalendarOffline =>
      'No internet. Still showing what was already loaded.';

  @override
  String get googleCalendarUnauthorized =>
      'Google is asking for permission again.';

  @override
  String get googleCalendarNotEnabled =>
      'Google Calendar access is not enabled yet in this app\'s Google project.';

  @override
  String get googleCalendarFailed =>
      'Google did not respond as expected. Try again later.';

  @override
  String get googleEventUntitled => 'Busy';

  @override
  String get googleEventReadOnly => 'Google Calendar event, view only.';

  @override
  String get googleEventLocation => 'Location';

  @override
  String get googleEventImport => 'Import to Cadence';

  @override
  String get googleEventBecomesTask =>
      'Becomes a task on the same day and time.';

  @override
  String googleEventBecomesRoutine(String rule) {
    return 'Becomes a repeating task ($rule).';
  }

  @override
  String get googleEventOnlyThisDate =>
      'Cadence can\'t repeat like this event. Only this date will be imported.';

  @override
  String get googleEventReadingRepeat => 'Checking how it repeats…';

  @override
  String get googleEventRepeatFailed =>
      'Couldn\'t check how it repeats. Check your connection and open the event again.';

  @override
  String googleBusy(String title, String start, String end) {
    return 'You already have $title then, from $start to $end.';
  }

  @override
  String googleBusyMore(int count, String title, String start, String end) {
    return 'You already have $title then, from $start to $end, and $count more.';
  }

  @override
  String get repeatMonthly => 'Monthly';

  @override
  String repeatEveryMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String get googleCalendarName => 'Google Calendar';

  @override
  String get repeatNever => 'Never';

  @override
  String get agendaOpenDay => 'Open day';

  @override
  String get agendaEmptyDay => 'Nothing on this day.';

  @override
  String agendaUntimed(int count) {
    return 'No time set · $count';
  }

  @override
  String agendaUntimedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items with no time',
      one: '1 item with no time',
    );
    return '$_temp0';
  }

  @override
  String agendaDayItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'nothing scheduled',
    );
    return '$_temp0';
  }
}
