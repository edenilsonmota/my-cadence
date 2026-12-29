// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'My Cadence';

  @override
  String get navTasks => 'Tareas';

  @override
  String get navAgenda => 'Agenda';

  @override
  String get navPomodoro => 'Pomodoro';

  @override
  String get navStats => 'Métricas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get navComponents => 'Componentes';

  @override
  String get actionSave => 'Guardar';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionCreate => 'Crear';

  @override
  String get actionEdit => 'Editar';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String get actionUndo => 'Deshacer';

  @override
  String get actionClose => 'Cerrar';

  @override
  String get actionSearch => 'Buscar';

  @override
  String get actionComplete => 'Completar';

  @override
  String get actionReopen => 'Reabrir';

  @override
  String get actionDismiss => 'Descartar';

  @override
  String get actionDownload => 'Descargar';

  @override
  String get actionMoreOptions => 'Más opciones';

  @override
  String get actionDecrease => 'Disminuir';

  @override
  String get actionIncrease => 'Aumentar';

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get themeAutomatic => 'Automático';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get settingsColor => 'Color';

  @override
  String get accentBlue => 'Azul hielo';

  @override
  String get accentYellow => 'Dorado';

  @override
  String get accentPink => 'Rosa';

  @override
  String get accentViolet => 'Lavanda';

  @override
  String get accentOrange => 'Coral';

  @override
  String get accentGreen => 'Menta';

  @override
  String get settingsLightsOut => 'Lights out (alto contraste)';

  @override
  String get settingsLightsOutHintDark =>
      'Negro puro (OLED) y texto en alto contraste en modo oscuro';

  @override
  String get settingsLightsOutHintLight =>
      'Se usa en modo oscuro o automático (negro puro y alto contraste)';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get languageAutomatic => 'Automático (dispositivo)';

  @override
  String get settingsNavBar => 'Barra de navegación';

  @override
  String navBarPreviewDetail(int count, int max) {
    return '$count de $max pestañas';
  }

  @override
  String get navBarHelper =>
      'La primera pestaña se abre con la app. Las pantallas fuera de la barra siguen en el menú lateral.';

  @override
  String get navBarInBar => 'En la barra';

  @override
  String get navBarInDrawer => 'En el menú lateral';

  @override
  String get navBarInitialTab => 'Pestaña inicial';

  @override
  String navBarInitialTabMin(int min) {
    return 'Pestaña inicial · mínimo $min pestañas';
  }

  @override
  String navBarMinLimit(int min) {
    return 'Mínimo $min pestañas en la barra';
  }

  @override
  String get navBarDrawerHint => 'Accesible desde el menú lateral';

  @override
  String get navBarRestoreDefault => 'Restaurar predeterminado';

  @override
  String navBarDragSemantics(String label) {
    return 'Arrastrar $label';
  }

  @override
  String get settingsPomodoro => 'Pomodoro';

  @override
  String get settingsFocusMinutes => 'Enfoque';

  @override
  String get settingsShortBreakMinutes => 'Pausa corta';

  @override
  String get settingsLongBreakMinutes => 'Pausa larga';

  @override
  String get settingsLongBreakEvery => 'Pausa larga cada';

  @override
  String settingsLongBreakEveryDetail(int count) {
    return '$count enfoques';
  }

  @override
  String get settingsAutoStartBreaks => 'Iniciar pausas automáticamente';

  @override
  String get settingsAutoStartBreaksHint =>
      'Al terminar el enfoque, la pausa comienza sola';

  @override
  String get settingsSoundOnEnd => 'Sonido al terminar';

  @override
  String get settingsVibrateOnEnd => 'Vibrar al terminar';

  @override
  String get settingsKeepScreenOn => 'Mantener la pantalla encendida';

  @override
  String get settingsKeepScreenOnHint =>
      'Mientras la pantalla de pomodoro esté abierta';

  @override
  String get settingsAllDayReminder => 'Todo el día';

  @override
  String settingsAllDayReminderHint(int hour) {
    return 'Tareas sin hora avisan a las $hour:00 (menos la antelación elegida)';
  }

  @override
  String get settingsBackup => 'Respaldo';

  @override
  String get settingsExportJson => 'Exportar JSON';

  @override
  String get settingsExportJsonHint => 'Todos los datos en un archivo';

  @override
  String get settingsImportJson => 'Importar JSON';

  @override
  String get settingsImportJsonHint =>
      'Combinar o reemplazar con datos de un respaldo';

  @override
  String get settingsUpdates => 'Actualizaciones';

  @override
  String updateVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get updateIdle => 'Toca para buscar una nueva versión';

  @override
  String get updateChecking => 'Buscando…';

  @override
  String get updateUpToDate => 'Tienes la versión más reciente';

  @override
  String updateAvailable(String version) {
    return 'Versión $version disponible';
  }

  @override
  String get updateError => 'No se pudo verificar. Inténtalo de nuevo.';

  @override
  String get todayOverdue => 'Atrasadas';

  @override
  String get todayUndated => 'Sin fecha';

  @override
  String get tasksLoadError => 'No se pudieron cargar las tareas.';

  @override
  String get tasksNew => 'Nueva tarea';

  @override
  String get tasksCreate => 'Crear tarea';

  @override
  String get tasksSearchHint => 'Buscar por título';

  @override
  String get tasksCloseSearch => 'Cerrar búsqueda';

  @override
  String get tasksFilterAndSort => 'Filtrar y ordenar';

  @override
  String get tasksNoMatches => 'Ninguna tarea coincide con estos filtros.';

  @override
  String get tasksClearFilters => 'Limpiar filtros';

  @override
  String get taskKindSimple => 'Simple';

  @override
  String get taskKindStudy => 'Estudio';

  @override
  String get taskKindRoutine => 'Rutina';

  @override
  String get taskKindEvent => 'Evento';

  @override
  String get taskStatusTodo => 'Por hacer';

  @override
  String get taskStatusDoing => 'En curso';

  @override
  String get taskStatusDone => 'Hecha';

  @override
  String get priorityNone => 'Ninguna';

  @override
  String get priorityLow => 'Baja';

  @override
  String get priorityMedium => 'Media';

  @override
  String get priorityHigh => 'Alta';

  @override
  String get reminderModeNotification => 'Notificación';

  @override
  String get reminderModeAlarm => 'Alarma';

  @override
  String get reminderModeNotificationHint =>
      'Un aviso discreto, con el sonido normal.';

  @override
  String get reminderModeAlarmHint =>
      'En el móvil, suena como un despertador: fuerte y sin parar hasta que respondas. Se puede posponer.';

  @override
  String get reminderFullScreenBanner =>
      'Para mostrarse en la pantalla bloqueada, permite notificaciones en pantalla completa en los ajustes de Android.';

  @override
  String get reminderAllowFullScreen => 'Permitir pantalla completa';

  @override
  String get fieldTitle => 'Título';

  @override
  String get fieldNotes => 'Notas';

  @override
  String get fieldPriority => 'Prioridad';

  @override
  String get fieldAllDay => 'Todo el día';

  @override
  String get fieldStart => 'Inicio';

  @override
  String get fieldDue => 'Plazo';

  @override
  String get fieldNoDate => 'Sin fecha';

  @override
  String get fieldRepeat => 'Repetir';

  @override
  String get repeatNo => 'No se repite';

  @override
  String get repeatDaily => 'Cada día';

  @override
  String get repeatWeekly => 'Semanal';

  @override
  String get repeatEvery => 'Cada';

  @override
  String get fieldAlarm => 'Alarma';

  @override
  String get fieldReminder => 'Recordatorio';

  @override
  String get reminderNone => 'Ninguno';

  @override
  String get reminderAtTime => 'A la hora';

  @override
  String get reminder5Min => '5 min antes';

  @override
  String get reminder10Min => '10 min antes';

  @override
  String get reminder15Min => '15 min antes';

  @override
  String get reminder30Min => '30 min antes';

  @override
  String get reminder1Hour => '1 hora antes';

  @override
  String get reminder1Day => '1 día antes';

  @override
  String get fieldTags => 'Etiquetas';

  @override
  String get tagNew => 'Nueva etiqueta';

  @override
  String get fieldIconAndColor => 'Ícono y color';

  @override
  String get quickDateToday => 'Hoy';

  @override
  String get quickDateTomorrow => 'Mañana';

  @override
  String get quickDateNextWeek => 'En una semana';

  @override
  String get pomodoroFocus => 'Enfoque';

  @override
  String get pomodoroShortBreak => 'Pausa corta';

  @override
  String get pomodoroLongBreak => 'Pausa larga';

  @override
  String get pomodoroStart => 'Iniciar';

  @override
  String get pomodoroPause => 'Pausar';

  @override
  String get pomodoroResume => 'Reanudar';

  @override
  String get pomodoroStop => 'Detener';

  @override
  String get pomodoroNoTask => 'Sin tarea';

  @override
  String get pomodoroPickTask => 'Tarea de enfoque';

  @override
  String get pomodoroPausedSuffix => 'pausado';

  @override
  String get pomodoroFocusDone => '¡Enfoque completado!';

  @override
  String get pomodoroFocusDoneShort => 'Enfoque completado';

  @override
  String pomodoroBreakDone(String kind) {
    return '$kind terminada';
  }

  @override
  String pomodoroNextRunning(String kind) {
    return '$kind en curso';
  }

  @override
  String pomodoroNextLabel(String kind) {
    return 'Siguiente: $kind';
  }

  @override
  String pomodoroStartNext(String kind) {
    return 'Iniciar $kind';
  }

  @override
  String pomodoroCompleteTask(String title) {
    return 'Completar \"$title\"';
  }

  @override
  String get pomodoroCycleProgress => 'Progreso del ciclo';

  @override
  String get agendaGoToday => 'Ir a hoy';

  @override
  String get agendaGoToDate => 'Ir a la fecha';

  @override
  String get agendaDay => 'Día';

  @override
  String get agendaWeek => 'Semana';

  @override
  String get agendaMonth => 'Mes';

  @override
  String get agendaCompletedPomodoros => 'Pomodoros realizados';

  @override
  String get reviewNameLabel => 'Nombre';

  @override
  String get statsStartFocus => 'Iniciar enfoque';

  @override
  String get statsNoFocusGroup => 'Ningún enfoque en el período.';

  @override
  String get accountTooltip => 'Cuenta y sincronización';

  @override
  String get accountSyncing => 'Sincronizando';

  @override
  String get accountOffline => 'Sin conexión: sincroniza luego';

  @override
  String get accountPending => 'Cambios por sincronizar';

  @override
  String get accountError => 'Error de sincronización';

  @override
  String get accountSynced => 'Sincronizado';

  @override
  String get actionClear => 'Limpiar';

  @override
  String get actionBack => 'Volver';

  @override
  String get actionAdd => 'Añadir';

  @override
  String get actionRename => 'Renombrar';

  @override
  String get actionDrag => 'Arrastrar';

  @override
  String get tasksEmptyCreated => 'Ninguna tarea creada.';

  @override
  String get tasksExpandSubtasks => 'Mostrar subtareas';

  @override
  String get tasksCollapseSubtasks => 'Ocultar subtareas';

  @override
  String get tasksSortBy => 'Ordenar por';

  @override
  String get tasksSortManual => 'Manual';

  @override
  String get tasksSortDue => 'Fecha límite';

  @override
  String get tasksSortPriority => 'Prioridad';

  @override
  String get tasksSortNewest => 'Más recientes';

  @override
  String get tasksSortTitle => 'Título';

  @override
  String get taskLoadOneError => 'No se pudo cargar la tarea.';

  @override
  String get taskNotFound => 'Tarea no encontrada.';

  @override
  String get taskSingular => 'Tarea';

  @override
  String get subtaskSingular => 'Subtarea';

  @override
  String subtaskOf(String title) {
    return 'Subtarea de $title';
  }

  @override
  String get taskChangeStatus => 'Cambiar estado';

  @override
  String get fieldRecurrence => 'Repetición';

  @override
  String get subtasksSection => 'Subtareas';

  @override
  String get subtasksAddHint => 'Añadir subtarea';

  @override
  String get routineHistory => 'Historial';

  @override
  String get routineNotCompletedYet => 'Aún no completada';

  @override
  String routineStreakDays(int count, String unit) {
    return '$count $unit';
  }

  @override
  String get routineDaySingular => 'día seguido';

  @override
  String get routineDayPlural => 'días seguidos';

  @override
  String get routineTimeSingular => 'vez seguida';

  @override
  String get routineTimePlural => 'veces seguidas';

  @override
  String get routineEnded => 'Rutina finalizada: era la última ocurrencia.';

  @override
  String routineNext(String when) {
    return 'Rutina completada. Próxima: $when.';
  }

  @override
  String taskDeleted(String title) {
    return '\"$title\" eliminada';
  }

  @override
  String taskDeletedWithSubtasks(String title, int count) {
    return '\"$title\" y $count subtarea(s) eliminadas';
  }

  @override
  String reminderMinutesBefore(int minutes) {
    return '$minutes min antes';
  }

  @override
  String hubFocusSessions(int count, String unit) {
    return '$count $unit de enfoque (incluye subtareas)';
  }

  @override
  String get unitSession => 'sesión';

  @override
  String get unitSessions => 'sesiones';

  @override
  String agendaNextTaskIn(String wait) {
    return 'Próxima tarea en $wait';
  }

  @override
  String get agendaSearchTask => 'Buscar tarea';

  @override
  String get agendaNoDatedTasks => 'No se encontraron tareas con fecha.';

  @override
  String get agendaAllDayShort => 'sin\nhora';

  @override
  String get agendaRoutineRescheduled =>
      'Rutina reprogramada (todas las ocurrencias).';

  @override
  String get statsDeletedTask => 'Tarea eliminada';

  @override
  String get statsNoTag => 'Sin etiqueta';

  @override
  String get statsDeletedTag => 'Etiqueta eliminada';

  @override
  String get settingsAlarmDiagnostics => 'Diagnóstico de alarmas';

  @override
  String get settingsAlarmDiagnosticsOk => 'Todo listo para sonar';

  @override
  String settingsAlarmDiagnosticsIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ajustes recomendados',
      one: '1 ajuste recomendado',
    );
    return '$_temp0';
  }

  @override
  String get diagnosticsRefresh => 'Verificar de nuevo';

  @override
  String get diagnosticsOpenSettings => 'Abrir';

  @override
  String get diagnosticsSummaryOk =>
      'Tu dispositivo está listo para entregar tus recordatorios y alarmas a tiempo.';

  @override
  String get diagnosticsSummaryIssues =>
      'Algunos ajustes de Android pueden bloquear o retrasar tus recordatorios.';

  @override
  String get diagNotificationsTitle => 'Notificaciones de la app';

  @override
  String get diagNotificationsOk => 'Permitidas por Android.';

  @override
  String get diagNotificationsOff =>
      'Desactivadas: no aparecerá ningún recordatorio ni alarma.';

  @override
  String get diagRemindersChannelTitle => 'Canal de recordatorios';

  @override
  String get diagRemindersChannelOk => 'Sonido y avisos habilitados.';

  @override
  String get diagRemindersChannelMuted =>
      'El canal está silenciado: las notificaciones normales no sonarán.';

  @override
  String get diagAlarmsChannelTitle => 'Canal de alarmas';

  @override
  String get diagAlarmsChannelOk => 'Canal de alarma habilitado.';

  @override
  String get diagAlarmsChannelMuted =>
      'El canal está silenciado: las tareas en modo Alarma no sonarán.';

  @override
  String get diagExactAlarmsTitle => 'Alarmas exactas';

  @override
  String get diagExactAlarmsOk => 'La app puede programar al minuto exacto.';

  @override
  String get diagExactAlarmsDenied =>
      'Denegado: los recordatorios pueden retrasarse o fallar.';

  @override
  String get diagFullScreenTitle => 'Alarmas en pantalla completa';

  @override
  String get diagFullScreenOk => 'Puede mostrarse sobre la pantalla bloqueada.';

  @override
  String get diagFullScreenDenied =>
      'Sin permiso: la alarma puede no abrirse en la pantalla bloqueada.';

  @override
  String get diagBatteryTitle => 'Optimización de batería';

  @override
  String get diagBatteryOk => 'Sin restricciones en segundo plano.';

  @override
  String get diagBatteryRestricted =>
      'Con restricción: dispositivos (ej. apps en suspensión de Samsung) pueden retrasar alarmas.';

  @override
  String get formDiagnosticsWarning =>
      'Este recordatorio podría no sonar: revisa los permisos de notificación y alarma.';

  @override
  String get formDiagnosticsAction => 'Ver diagnóstico';

  @override
  String get actionSnooze => 'Posponer';

  @override
  String get snooze10Min => '10 min';

  @override
  String get snooze1Hour => '1 h';

  @override
  String snoozeTomorrowMorning(String time) {
    return 'Mañana temprano ($time)';
  }

  @override
  String snoozedUntil(String when) {
    return 'Recordatorio pospuesto para $when.';
  }

  @override
  String get settingsDailySummary => 'Avisar todos los días';

  @override
  String settingsDailySummaryHint(int hour) {
    return 'Avisa sobre tareas de hoy y atrasadas a las $hour:00';
  }

  @override
  String get settingsDailySummaryOffHint =>
      'Recibe un resumen diario de tareas pendientes';

  @override
  String get settingsHourLabel => 'Hora';

  @override
  String get fieldReminders => 'Recordatorios';

  @override
  String get fieldNagIfOverdue => 'Insistir si se atrasa';

  @override
  String nagHubDetail(int minutes, int max) {
    return 'Cada $minutes min (hasta $max×)';
  }

  @override
  String get actionImport => 'Importar';

  @override
  String get cardFront => 'Anverso';

  @override
  String get cardBack => 'Reverso';

  @override
  String get syncCloudHasData => 'Ya hay datos en la nube';

  @override
  String get syncCloudHasDataOtherAccount =>
      'La nueva cuenta tiene un Google Drive diferente con datos de My Cadence. ¿Qué hacer con los datos de este dispositivo?';

  @override
  String get syncCloudHasDataThisAccount =>
      'Esta cuenta ya tiene datos de My Cadence. ¿Qué hacer con los datos de este dispositivo?';

  @override
  String get syncUseCloudOnly => 'Usar solo los de la nube';

  @override
  String get syncMerge => 'Combinar';

  @override
  String get syncCloudLoaded =>
      'Datos de la nube cargados. Se guardó una copia de los anteriores.';

  @override
  String get backupRestoreCopy => 'Restaurar copia';

  @override
  String get backupDailyCopyHint => 'La app guarda una copia por día';

  @override
  String get syncWithDrive => 'Sincroniza con Google Drive';

  @override
  String get syncDriveExplain =>
      'Tus datos quedan en una carpeta privada de la app en tu Google Drive, usando tu espacio. Solo esta app ve esa carpeta.';

  @override
  String get syncConnectGoogle => 'Conectar con Google';

  @override
  String get syncNotConfigured =>
      'El inicio de sesión con Google aún no está configurado en esta app.';

  @override
  String get syncStatusSyncing => 'Sincronizando…';

  @override
  String get syncStatusOffline => 'Sin conexión. Se sincroniza al volver.';

  @override
  String get syncStatusPending => 'Cambios por sincronizar';

  @override
  String get syncStatusError => 'Error al sincronizar';

  @override
  String syncStatusSyncedAgo(String ago) {
    return 'Sincronizado $ago';
  }

  @override
  String get syncStatusNever => 'Aún no sincronizado';

  @override
  String get syncAgoNow => 'hace un momento';

  @override
  String syncAgoMinutes(int count) {
    return 'hace $count min';
  }

  @override
  String syncAgoHours(int count) {
    return 'hace $count h';
  }

  @override
  String syncAgoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String get syncSignInAgain => 'Iniciar sesión de nuevo';

  @override
  String get syncUseCloudData => 'Usar los datos de la nube';

  @override
  String get syncNow => 'Sincronizar ahora';

  @override
  String get syncAuto => 'Sincronización automática';

  @override
  String get syncAutoHint => 'Al abrir, al volver a la app y tras cambios';

  @override
  String get syncSwitchAccount => 'Cambiar cuenta';

  @override
  String get syncDisconnect => 'Desconectar';

  @override
  String get syncDisconnected =>
      'Desconectado. Los datos siguen en este dispositivo.';

  @override
  String get syncDeviceName => 'Nombre de este dispositivo';

  @override
  String get syncLog => 'Registro de sync';

  @override
  String get syncLogEmpty => 'Aún no hay sincronizaciones.';

  @override
  String get backupExported => 'Copia exportada.';

  @override
  String get backupNoCopies => 'Aún no hay copias guardadas.';

  @override
  String get backupReplaceAllQuestion => '¿Reemplazar todo?';

  @override
  String get backupReplaceWarning =>
      'Los datos de este dispositivo se reemplazarán por los del archivo. Antes se guarda una copia de los datos actuales en la app.';

  @override
  String get backupReplace => 'Reemplazar';

  @override
  String get backupReplaced =>
      'Datos reemplazados. Se guardó una copia de los anteriores.';

  @override
  String get backupNothingNew => 'Nada nuevo en el archivo.';

  @override
  String backupMerged(int inserted, int updated, int deleted) {
    return 'Copia combinada: $inserted nuevos, $updated actualizados, $deleted eliminados.';
  }

  @override
  String get backupImportTitle => 'Importar copia';

  @override
  String backupFrom(String when) {
    return 'De $when';
  }

  @override
  String countTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
    );
    return '$_temp0';
  }

  @override
  String get backupMerge => 'Combinar';

  @override
  String get backupMergeHint =>
      'Combina con los datos de este dispositivo. No se borra nada.';

  @override
  String get backupReplaceAll => 'Reemplazar todo';

  @override
  String get backupReplaceAllHint =>
      'Reemplaza los datos de este dispositivo por los del archivo.';

  @override
  String get pickerIcon => 'Icono';

  @override
  String get pickerColor => 'Color';

  @override
  String get pickerUseDefault => 'Usar predeterminado';

  @override
  String get pickerColorSection => 'Color';

  @override
  String get pickerSearchIcon => 'Buscar icono';

  @override
  String get actionApply => 'Aplicar';

  @override
  String timelineFocus(String range) {
    return 'Enfoque $range';
  }

  @override
  String get fieldWhen => 'Cuándo';

  @override
  String get repeatStarts => 'Empieza';

  @override
  String get repeatEnds => 'Termina';

  @override
  String get remindersNeedDate => 'Elige un día en Cuándo para recibir avisos.';

  @override
  String reminderOnTheDay(int hour) {
    return 'El día, a las ${hour}h';
  }

  @override
  String reminderDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días antes',
      one: '1 día antes',
    );
    return '$_temp0';
  }

  @override
  String reminderWeeksBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semanas antes',
      one: '1 semana antes',
    );
    return '$_temp0';
  }

  @override
  String remindersPreview(String when) {
    return 'Avisos: $when.';
  }

  @override
  String remindersPreviewFirst(String when) {
    return 'La primera vez: $when.';
  }

  @override
  String get manualTimeLog => 'Registrar tiempo';

  @override
  String get manualTimeTitle => 'Registrar tiempo dedicado';

  @override
  String get manualTimeHint =>
      'Para cuando trabajaste sin el pomodoro. Cuenta en el tiempo de foco y en las métricas, pero no como pomodoro completado.';

  @override
  String get manualTimeHours => 'Horas';

  @override
  String get manualTimeMinutes => 'Minutos';

  @override
  String get manualTimeDay => 'Día';

  @override
  String get manualTimeStart => 'Empezó a las';

  @override
  String manualTimeSaved(String duration) {
    return '$duration registrados.';
  }

  @override
  String get manualTimeEntries => 'Registros manuales';

  @override
  String get manualTimeDelete => 'Eliminar registro';

  @override
  String get taskStatusPaused => 'Pausada';

  @override
  String get rescheduleAction => 'Reprogramar';

  @override
  String get rescheduleChoose => 'Elegir fecha';

  @override
  String rescheduledTo(String date) {
    return 'Reprogramada para $date.';
  }

  @override
  String get rescheduleResumesHint =>
      'Reprogramar también reanuda la tarea pausada.';

  @override
  String get pausedBanner =>
      'Pausada: no aparece en Hoy, atrasadas ni recordatorios hasta reanudarla.';

  @override
  String get actionResume => 'Reanudar';

  @override
  String get fieldEstimatedTime => 'Tiempo previsto';

  @override
  String get quickAddHint => '¿Qué hay que hacer?';

  @override
  String get searchAllTooltip => 'Buscar tareas';

  @override
  String get searchHint => 'Buscar tareas';

  @override
  String get searchIntro =>
      'Escribe al menos 2 letras. La búsqueda mira el título y las notas de las tareas.';

  @override
  String get searchNoResults => 'No se encontró nada.';

  @override
  String get searchClear => 'Limpiar';

  @override
  String get weekReviewTitle => 'Revisión semanal';

  @override
  String get weekPrevious => 'Semana anterior';

  @override
  String get weekNext => 'Semana siguiente';

  @override
  String get weekCompleted => 'Completadas';

  @override
  String get weekRoutines => 'Rutinas cumplidas';

  @override
  String get weekFocus => 'Foco';

  @override
  String get weekByTag => 'Tiempo por etiqueta';

  @override
  String get weekNoFocus => 'Sin tiempo de foco esta semana.';

  @override
  String get weekOverdue => 'Quedó atrás';

  @override
  String get weekNoOverdue => 'Nada atrasado. ¡Bien!';

  @override
  String get weekAllToToday => 'Todas para hoy';

  @override
  String weekMovedToToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas movidas a hoy.',
      one: '1 tarea movida a hoy.',
    );
    return '$_temp0';
  }

  @override
  String get weekNoCompleted => 'Ninguna tarea completada esta semana.';

  @override
  String get templateSave => 'Guardar como plantilla';

  @override
  String get templateName => 'Nombre de la plantilla';

  @override
  String templateSaved(String name) {
    return 'Plantilla \"$name\" guardada.';
  }

  @override
  String get templateUse => 'Plantilla';

  @override
  String get templatePickTitle => 'Crear desde una plantilla';

  @override
  String get templatePickHint =>
      'La tarea se crea con etiquetas, apariencia, estimación, recordatorios y subtareas de la plantilla; luego elige las fechas.';

  @override
  String get templateDelete => 'Eliminar plantilla';

  @override
  String templateSubtasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subtareas',
      one: '1 subtarea',
      zero: 'sin subtareas',
    );
    return '$_temp0';
  }

  @override
  String get weekReviewShort => 'Semana';

  @override
  String get navTags => 'Etiquetas';

  @override
  String get tagEdit => 'Editar etiqueta';

  @override
  String get tagOptions => 'Opciones de la etiqueta';

  @override
  String get tagDuplicateError => 'Ya existe una etiqueta con ese nombre.';

  @override
  String get tagsEmpty => 'Aún no hay etiquetas creadas.';

  @override
  String get tagsLoadError => 'No se pudieron cargar las etiquetas.';

  @override
  String tagTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
      zero: 'Ninguna tarea',
    );
    return '$_temp0';
  }

  @override
  String tagDeleteTitle(String name) {
    return '¿Eliminar \"$name\"?';
  }

  @override
  String get tagDeleteUnusedMessage => 'Ninguna tarea usa esta etiqueta.';

  @override
  String tagDeleteUsedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta etiqueta está en $count tareas; perderán la etiqueta.',
      one: 'Esta etiqueta está en 1 tarea; perderá la etiqueta.',
    );
    return '$_temp0';
  }

  @override
  String tagDeleted(String name) {
    return 'Etiqueta \"$name\" eliminada.';
  }

  @override
  String get tagViewTasks => 'Ver tareas';

  @override
  String get navTrash => 'Papelera';

  @override
  String get trashHint =>
      'Los elementos eliminados quedan aquí para restaurarlos.';

  @override
  String get trashEmpty => 'La papelera está vacía.';

  @override
  String get trashFilterAll => 'Todo';

  @override
  String get trashKindTask => 'Tarea';

  @override
  String get trashKindTag => 'Etiqueta';

  @override
  String get trashRestore => 'Restaurar';

  @override
  String trashRestored(String title) {
    return '\"$title\" restaurado.';
  }

  @override
  String get repeatSkipMissed => 'Saltar los días perdidos';

  @override
  String get repeatSkipMissedHint => 'No acumula tareas atrasadas';

  @override
  String routineMissedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no completadas',
      one: '1 no completada',
    );
    return '$_temp0';
  }

  @override
  String get routineMarkAsDone => 'Marcar como completada';

  @override
  String get routineMissedDialogTitle => 'Ocurrencia no completada';

  @override
  String routineMissedDialogBody(String title) {
    return '\"$title\" no se completó este día. Puedes marcarla como completada o abrir la tarea.';
  }

  @override
  String get routineOpenTask => 'Abrir tarea';

  @override
  String routineDoneCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completadas',
      one: '1 completada',
    );
    return '$_temp0';
  }

  @override
  String get routineHistorySearchHint => 'Buscar por día (ej.: 26/11 o jue)';

  @override
  String get routineHistoryPickDate => 'Filtrar por fecha';

  @override
  String routineHistoryFilterAll(int count) {
    return 'Todos ($count)';
  }

  @override
  String routineHistoryFilterDone(int count) {
    return 'Completadas ($count)';
  }

  @override
  String routineHistoryFilterMissed(int count) {
    return 'No completadas ($count)';
  }

  @override
  String get routineHistoryEmpty => 'Aún no hay ocurrencias registradas.';

  @override
  String get routineHistoryNoMatches =>
      'No se encontraron días para este filtro.';

  @override
  String get routineStatusDone => 'Completada';

  @override
  String get routineStatusMissed => 'No completada';

  @override
  String get routineMarkAsMissed => 'Marcar como no completada';

  @override
  String get shareReceiveTitle => 'Guardar en Cadence';

  @override
  String get shareSavedTask => 'Tarea guardada.';

  @override
  String get settingsDailyFocusGoal => 'Meta diaria de enfoque';

  @override
  String get settingsDailyGoalOff => 'Desactivada';

  @override
  String get dailyGoalFocusToday => 'Enfoque hoy';

  @override
  String countTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etiquetas',
      one: '1 etiqueta',
    );
    return '$_temp0';
  }

  @override
  String get notesHint => 'Notas o enlaces';

  @override
  String get fieldRemind => 'Recordar';

  @override
  String get actionDone => 'Listo';

  @override
  String get actionChoose => 'Elegir';

  @override
  String get whenNextMonday => 'Próximo lunes';

  @override
  String get whenOtherDate => 'Otra fecha';

  @override
  String get allDayHint => 'Sin hora fija';

  @override
  String get whenNoEnd => 'Sin fin';

  @override
  String get whenSpanStart => 'Empieza otro día';

  @override
  String get whenNoDateSentence => 'Queda sin fecha, en la lista de tareas.';

  @override
  String whenAllDaySentence(String when) {
    return '$when, todo el día.';
  }

  @override
  String whenAtSentence(String when, String time) {
    return '$when a las $time.';
  }

  @override
  String get repeatWorkdays => 'Días laborables';

  @override
  String repeatEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semanas',
      one: '1 semana',
    );
    return '$_temp0';
  }

  @override
  String get repeatHasEnd => 'Tiene fecha de fin';

  @override
  String get repeatEndsOff => 'Se repite hasta que lo pares';

  @override
  String repeatEndsOn(String date) {
    return 'Termina el $date';
  }

  @override
  String get repeatOnce => 'Ocurre una sola vez.';

  @override
  String repeatUpcoming(String dates) {
    return 'Próximas: $dates.';
  }

  @override
  String repeatUpcomingAt(String dates, String time) {
    return 'Próximas: $dates, a las $time.';
  }

  @override
  String get remindAgainEvery => 'Si no la termino, avisar de nuevo cada';

  @override
  String get remindAgainNo => 'No';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String get reminderSameDay => 'El mismo día';

  @override
  String get remindersNone => 'Sin aviso';

  @override
  String get remindersNoneSentence => 'Ningún aviso para esta tarea.';

  @override
  String remindersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avisos',
      one: '1 aviso',
    );
    return '$_temp0';
  }

  @override
  String get tagsNoneSelected => 'Ninguna';

  @override
  String get estimateOther => 'Otro tiempo';

  @override
  String get statsPeriodWeek => 'Semana';

  @override
  String get statsPeriodMonth => 'Mes';

  @override
  String get statsPeriodHalfYear => '6 meses';

  @override
  String get statsFocusWeek => 'Foco esta semana';

  @override
  String get statsFocusMonth => 'Foco este mes';

  @override
  String get statsFocusHalfYear => 'Foco en los últimos 6 meses';

  @override
  String get statsPreviousWeek => 'la semana pasada';

  @override
  String get statsPreviousMonth => 'el mes pasado';

  @override
  String get statsPreviousHalfYear => 'los 6 meses anteriores';

  @override
  String statsGoalLine(String goal, int done, int days) {
    return 'La línea es tu meta de $goal al día: cumplida en $done de $days días.';
  }

  @override
  String get statsWhereTime => 'A dónde fue el tiempo';

  @override
  String get statsByTask => 'Por tarea';

  @override
  String get statsByTag => 'Por etiqueta';

  @override
  String get statsOthers => 'Otros';

  @override
  String get statsRoutines => 'Rutinas';

  @override
  String statsRoutineOf(int done, int total) {
    return '$done de $total';
  }

  @override
  String get statsRoutineLegend =>
      'Lleno es hecho, rojo es perdido, contorno es lo que falta.';

  @override
  String get statsNoRoutines => 'Ninguna rutina en este período.';

  @override
  String get statsPlannedDone => 'Previsto y realizado';

  @override
  String statsTook(String done, String planned) {
    return 'llevó $done, previsto $planned';
  }

  @override
  String get statsPlannedLegend => 'La marca indica el tiempo previsto.';

  @override
  String get statsNoPlanned =>
      'Ninguna tarea con tiempo previsto tuvo foco en este período.';

  @override
  String todayProgress(int done, int total, int left) {
    return '$done de $total hechas, faltan $left';
  }

  @override
  String get todayAllDone => 'Todo hecho por hoy';

  @override
  String get tasksOpen => 'Abiertas';

  @override
  String get tasksDone => 'Hechas';

  @override
  String get tasksUpcoming => 'Próximos días';

  @override
  String get tasksPausedGroup => 'Pausadas';

  @override
  String get tasksNoRoutines => 'Ninguna rutina todavía.';

  @override
  String get tasksNoneDone => 'Ninguna tarea hecha todavía.';

  @override
  String taskSubtasksOf(int done, int total) {
    return '$done de $total subtareas';
  }

  @override
  String taskExpected(String time) {
    return '$time previsto';
  }

  @override
  String taskPriorityMeta(String label) {
    return 'prioridad $label';
  }

  @override
  String pomodoroFocusOf(int n, int total) {
    return 'Foco $n de $total';
  }

  @override
  String pomodoroEndsAt(String time) {
    return 'termina a las $time';
  }

  @override
  String pomodoroSkipTo(String kind) {
    return 'Saltar a $kind';
  }

  @override
  String taskFocused(String time) {
    return '$time de foco';
  }

  @override
  String taskUntil(String time) {
    return 'hasta $time';
  }

  @override
  String whenFromToSentence(String when, String from, String to) {
    return '$when, de $from a $to.';
  }

  @override
  String get settingsThemeAndColor => 'Tema y color';

  @override
  String settingsMinutes(int count) {
    return '$count min';
  }

  @override
  String get settingsFocusSection => 'Tareas y enfoque';

  @override
  String settingsPomodoroSummary(int focus, int pause) {
    return '$focus min de enfoque, $pause de pausa';
  }

  @override
  String get settingsReminders => 'Recordatorios';

  @override
  String settingsRemindersSummary(int hour, String summary) {
    return 'Todo el día a las $hour h, resumen diario $summary';
  }

  @override
  String settingsSummaryAt(int hour) {
    return 'a las $hour h';
  }

  @override
  String get settingsSummaryOff => 'desactivado';

  @override
  String get accountConnect => 'Conectar cuenta';

  @override
  String get accountConnectHint => 'Tus datos solo están en este dispositivo';

  @override
  String get syncDeviceSection => 'Este dispositivo';

  @override
  String get settingsBehavior => 'Comportamiento';

  @override
  String get insightTitleWeek => 'Tu semana hasta ahora';

  @override
  String get insightTitleMonth => 'Tu mes hasta ahora';

  @override
  String get insightTitleHalfYear => 'Tus últimos 6 meses';

  @override
  String get insightMore => 'Cuéntame más';

  @override
  String get insightWeek => 'la semana';

  @override
  String get insightMonth => 'el mes';

  @override
  String insightFocusUpA(String total, String diff, String period) {
    return 'Te enfocaste $total, $diff más que $period hasta ahora.';
  }

  @override
  String insightFocusUpB(String total, String diff, String period) {
    return 'Buen ritmo: $total de enfoque, $diff más que $period hasta ahora.';
  }

  @override
  String insightFocusDownA(String total, String diff, String period) {
    return 'Te enfocaste $total, $diff menos que $period hasta ahora.';
  }

  @override
  String insightFocusDownB(String total, String diff, String period) {
    return 'Un poco más ligero: $total de enfoque, $diff menos que $period hasta ahora.';
  }

  @override
  String insightFocusSame(String total, String period) {
    return 'Te enfocaste $total, casi lo mismo que $period hasta ahora.';
  }

  @override
  String insightFocusOnly(String total) {
    return 'Te enfocaste $total hasta ahora.';
  }

  @override
  String insightDoneOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Completaste $count tareas.',
      one: 'Completaste 1 tarea.',
    );
    return '$_temp0';
  }

  @override
  String insightDoneUp(int count, int diff, String period) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Completaste $count tareas',
      one: 'Completaste 1 tarea',
    );
    return '$_temp0, $diff más que $period hasta ahora.';
  }

  @override
  String insightDoneDown(int count, int diff, String period) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Completaste $count tareas',
      one: 'Completaste 1 tarea',
    );
    return '$_temp0, $diff menos que $period hasta ahora.';
  }

  @override
  String get insightEmpty =>
      'Todavía tengo poco que contar. Empieza un enfoque o completa una tarea y te muestro qué cambió.';

  @override
  String insightLeadA(String tag, String time) {
    return 'Lo que más tiempo llevó fue $tag: $time.';
  }

  @override
  String insightLeadB(String tag, String time) {
    return '$tag quedó en primer lugar, con $time.';
  }

  @override
  String insightLeadChanged(String tag, String other, String time) {
    return '$tag superó a $other y ahora lidera, con $time.';
  }

  @override
  String insightTagUp(String tag, String diff, String period) {
    return '$tag recibió $diff más que $period.';
  }

  @override
  String insightTagDown(String tag, String before, String time) {
    return '$tag bajó de $before a $time.';
  }

  @override
  String insightTagGone(String tag, String before, String period) {
    return '$tag tuvo $before $period y nada por ahora.';
  }

  @override
  String insightProjection(
    String span,
    String time,
    String before,
    String period,
  ) {
    return 'A este ritmo, $span cerrará en unas $time, frente a $before $period.';
  }

  @override
  String insightGoalLeft(String time) {
    return 'Faltan $time para la meta de hoy.';
  }

  @override
  String get insightGoalDone => 'La meta de hoy ya está cumplida.';

  @override
  String insightEstimateOver(int percent) {
    return 'Tus tareas llevan un $percent% más de lo previsto. Conviene prever más tiempo.';
  }

  @override
  String insightEstimateOverTag(String tag, int percent) {
    return 'En $tag, las tareas llevan un $percent% más de lo previsto. Conviene prever más tiempo.';
  }

  @override
  String insightEstimateUnder(int percent) {
    return 'Tus tareas llevan un $percent% menos de lo previsto. Puedes prever menos tiempo.';
  }

  @override
  String insightEstimateUnderTag(String tag, int percent) {
    return 'En $tag, las tareas llevan un $percent% menos de lo previsto. Puedes prever menos tiempo.';
  }

  @override
  String insightRoutinePerfect(String task, int count) {
    return '$task está al día: $count de $count.';
  }

  @override
  String insightRoutineMissed(String task, int missed, int total) {
    return '$task quedó pendiente en $missed de $total días.';
  }

  @override
  String insightRoutineWeekday(String task, String weekday) {
    return 'El día más difícil de $task es $weekday.';
  }

  @override
  String insightDayPart(String part, int percent) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'morning': 'por la mañana',
      'afternoon': 'por la tarde',
      'other': 'por la noche',
    });
    return 'Tu enfoque ocurre más $_temp0: $percent% del tiempo.';
  }

  @override
  String insightOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas vencieron hace más de una semana.',
      one: '1 tarea venció hace más de una semana.',
    );
    return '$_temp0';
  }

  @override
  String get settingsSummarySection => 'Resumen diario';

  @override
  String syncStatusReceivedAgo(String ago) {
    return 'Recibido $ago · solo recibiendo';
  }

  @override
  String get syncSend => 'Enviar cambios de este equipo';

  @override
  String get syncSendHint =>
      'Desactivado, este equipo solo recibe: nada cambia en la nube desde aquí';

  @override
  String get syncOpenBrowserAgain => 'Abrir el navegador de nuevo';

  @override
  String get syncFinishInBrowser =>
      'Termina de iniciar sesión en el navegador y vuelve aquí.';

  @override
  String get desktopSection => 'En este equipo';

  @override
  String get desktopKeepInTray => 'Seguir en la barra al cerrar';

  @override
  String get desktopKeepInTrayHint =>
      'Cerrar la ventana solo la oculta: el Pomodoro y los recordatorios siguen';

  @override
  String get desktopReminders => 'Recordatorios de tareas';

  @override
  String get desktopRemindersHint => 'Desactívalos si el teléfono ya avisa';

  @override
  String get desktopOpen => 'Abrir Cadence';

  @override
  String get desktopQuit => 'Salir';

  @override
  String get desktopSnooze10 => 'Posponer 10 min';

  @override
  String trayRunning(String kind, int minutes) {
    return '$kind · faltan $minutes min';
  }

  @override
  String trayStart(String kind) {
    return 'Iniciar $kind';
  }

  @override
  String get trayNoTasks => 'Nada pendiente para hoy';

  @override
  String trayTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas abiertas hoy',
      one: '1 tarea abierta hoy',
    );
    return '$_temp0';
  }

  @override
  String hubFocusOf(String estimated) {
    return 'de $estimated previstos';
  }

  @override
  String hubRoutineDone(int done, int total) {
    return '$done de $total hechas';
  }

  @override
  String get insightBehindTitle => 'Lo que quedó atrás';

  @override
  String insightMissedTotal(int missed, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      missed,
      locale: localeName,
      other:
          '$missed de $total tareas previstas hasta ahora quedaron sin hacer.',
      one: '1 de $total tareas previstas hasta ahora quedó sin hacer.',
    );
    return '$_temp0';
  }

  @override
  String insightMissedTasks(String names) {
    return 'Pasó su día: $names.';
  }

  @override
  String insightMissedTasksMore(String names, int count) {
    return 'Pasó su día: $names y $count más.';
  }

  @override
  String get statsFocus => 'Foco';

  @override
  String get statsDone => 'Hechas';

  @override
  String get statsNotDone => 'Sin hacer';

  @override
  String get statsNoFocus => 'Ningún foco registrado en el período.';

  @override
  String manualTimeAlready(String time) {
    return 'ya registrado, a las $time';
  }

  @override
  String insightMissedTags(String tags) {
    return 'Dejaste sin hacer tareas de $tags.';
  }

  @override
  String remindSentence(String what) {
    return 'Recordatorio: $what.';
  }

  @override
  String get googleCalendarTitle => 'Sincronizar Google Calendar';

  @override
  String get googleCalendarOff => 'Desactivado';

  @override
  String googleCalendarShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count calendarios visibles',
      one: '1 calendario visible',
      zero: 'Ningún calendario visible',
    );
    return '$_temp0';
  }

  @override
  String get googleCalendarSwitchHint =>
      'Muestra los eventos de Google en la Agenda';

  @override
  String get googleCalendarNotice =>
      'Solo para ver. No se crea, cambia ni borra nada en tu Google Calendar, y tus tareas no se envían allí.';

  @override
  String get googleCalendarNeedsAccount =>
      'Conecta tu cuenta de Google para activarlo.';

  @override
  String get googleCalendarCalendars => 'Calendarios visibles';

  @override
  String googleCalendarUpdated(String when) {
    return 'Actualizado: $when';
  }

  @override
  String get googleCalendarLoading => 'Buscando los eventos…';

  @override
  String get googleCalendarWaiting =>
      'Autoriza en la ventana de Google que se abrió.';

  @override
  String get googleCalendarRefresh => 'Actualizar ahora';

  @override
  String get googleCalendarAuthorize => 'Autorizar de nuevo';

  @override
  String get googleCalendarOffline =>
      'Sin internet. Sigue mostrando lo ya cargado.';

  @override
  String get googleCalendarUnauthorized => 'Google pidió el permiso de nuevo.';

  @override
  String get googleCalendarNotEnabled =>
      'El acceso a Google Calendar aún no está activado en el proyecto de Google de esta app.';

  @override
  String get googleCalendarFailed =>
      'Google no respondió como se esperaba. Inténtalo más tarde.';

  @override
  String get googleEventUntitled => 'Ocupado';

  @override
  String get googleEventReadOnly =>
      'Evento de Google Calendar, solo para consulta.';

  @override
  String get googleEventLocation => 'Lugar';

  @override
  String get googleEventImport => 'Importar a Cadence';

  @override
  String get googleEventBecomesTask =>
      'Se convierte en una tarea con el mismo día y hora.';

  @override
  String googleEventBecomesRoutine(String rule) {
    return 'Se convierte en una tarea con repetición ($rule).';
  }

  @override
  String get googleEventOnlyThisDate =>
      'Cadence no puede repetir como este evento. Solo se importará esta fecha.';

  @override
  String get googleEventReadingRepeat => 'Viendo cómo se repite…';

  @override
  String get googleEventRepeatFailed =>
      'No se pudo ver cómo se repite. Revisa la conexión y abre el evento de nuevo.';

  @override
  String googleBusy(String title, String start, String end) {
    return 'A esa hora ya tienes $title, de $start a $end.';
  }

  @override
  String googleBusyMore(int count, String title, String start, String end) {
    return 'A esa hora ya tienes $title, de $start a $end, y $count más.';
  }

  @override
  String get repeatMonthly => 'Mensual';

  @override
  String repeatEveryMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '1 mes',
    );
    return '$_temp0';
  }

  @override
  String get googleCalendarName => 'Google Calendar';

  @override
  String get repeatNever => 'Nunca';

  @override
  String get agendaOpenDay => 'Abrir el día';

  @override
  String get agendaEmptyDay => 'Nada en este día.';

  @override
  String agendaUntimed(int count) {
    return 'Sin hora · $count';
  }

  @override
  String agendaUntimedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos sin hora',
      one: '1 elemento sin hora',
    );
    return '$_temp0';
  }

  @override
  String agendaDayItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
      zero: 'nada programado',
    );
    return '$_temp0';
  }
}
