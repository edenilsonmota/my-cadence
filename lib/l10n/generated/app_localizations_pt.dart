// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'My Cadence';

  @override
  String get navTasks => 'Tarefas';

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
  String get actionSave => 'Salvar';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionCreate => 'Criar';

  @override
  String get actionEdit => 'Editar';

  @override
  String get actionDelete => 'Excluir';

  @override
  String get actionUndo => 'Desfazer';

  @override
  String get actionClose => 'Fechar';

  @override
  String get actionSearch => 'Buscar';

  @override
  String get actionComplete => 'Concluir';

  @override
  String get actionReopen => 'Reabrir';

  @override
  String get actionDismiss => 'Dispensar';

  @override
  String get actionDownload => 'Baixar';

  @override
  String get actionMoreOptions => 'Mais opções';

  @override
  String get actionDecrease => 'Diminuir';

  @override
  String get actionIncrease => 'Aumentar';

  @override
  String get settingsAppearance => 'Aparência';

  @override
  String get themeAutomatic => 'Automático';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get settingsColor => 'Cor';

  @override
  String get accentBlue => 'Azul gelo';

  @override
  String get accentYellow => 'Dourado';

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
      'Preto puro (OLED) e texto em alto contraste no modo escuro';

  @override
  String get settingsLightsOutHintLight =>
      'Usado no modo escuro ou automático (preto puro e alto contraste)';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get languageAutomatic => 'Automático (celular)';

  @override
  String get settingsNavBar => 'Barra de navegação';

  @override
  String navBarPreviewDetail(int count, int max) {
    return '$count de $max abas';
  }

  @override
  String get navBarHelper =>
      'A primeira aba abre com o app. As telas fora da barra continuam no menu lateral.';

  @override
  String get navBarInBar => 'Na barra';

  @override
  String get navBarInDrawer => 'No menu lateral';

  @override
  String get navBarInitialTab => 'Aba inicial';

  @override
  String navBarInitialTabMin(int min) {
    return 'Aba inicial · mínimo de $min abas';
  }

  @override
  String navBarMinLimit(int min) {
    return 'Mínimo de $min abas na barra';
  }

  @override
  String get navBarDrawerHint => 'Acessível pelo menu lateral';

  @override
  String get navBarRestoreDefault => 'Restaurar padrão';

  @override
  String navBarDragSemantics(String label) {
    return 'Arrastar $label';
  }

  @override
  String get settingsPomodoro => 'Pomodoro';

  @override
  String get settingsFocusMinutes => 'Foco';

  @override
  String get settingsShortBreakMinutes => 'Pausa curta';

  @override
  String get settingsLongBreakMinutes => 'Pausa longa';

  @override
  String get settingsLongBreakEvery => 'Pausa longa a cada';

  @override
  String settingsLongBreakEveryDetail(int count) {
    return '$count focos';
  }

  @override
  String get settingsAutoStartBreaks => 'Iniciar pausas sozinho';

  @override
  String get settingsAutoStartBreaksHint =>
      'Ao fim do foco, a pausa começa automaticamente';

  @override
  String get settingsSoundOnEnd => 'Som ao terminar';

  @override
  String get settingsVibrateOnEnd => 'Vibrar ao terminar';

  @override
  String get settingsKeepScreenOn => 'Manter a tela ligada';

  @override
  String get settingsKeepScreenOnHint =>
      'Enquanto a tela do pomodoro estiver aberta';

  @override
  String get settingsAllDayReminder => 'Dia inteiro';

  @override
  String settingsAllDayReminderHint(int hour) {
    return 'Tarefas sem hora lembram às ${hour}h (menos a antecedência escolhida)';
  }

  @override
  String get settingsBackup => 'Backup';

  @override
  String get settingsExportJson => 'Exportar JSON';

  @override
  String get settingsExportJsonHint => 'Todos os dados num arquivo';

  @override
  String get settingsImportJson => 'Importar JSON';

  @override
  String get settingsImportJsonHint =>
      'Mesclar ou substituir pelos dados de um backup';

  @override
  String get settingsUpdates => 'Atualizações';

  @override
  String updateVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get updateIdle => 'Toque para procurar uma versão nova';

  @override
  String get updateChecking => 'Verificando…';

  @override
  String get updateUpToDate => 'Você está na versão mais recente';

  @override
  String updateAvailable(String version) {
    return 'Versão $version disponível';
  }

  @override
  String get updateError => 'Não foi possível verificar. Tente de novo.';

  @override
  String get todayOverdue => 'Atrasadas';

  @override
  String get todayUndated => 'Sem data';

  @override
  String get tasksLoadError => 'Não foi possível carregar as tarefas.';

  @override
  String get tasksNew => 'Nova tarefa';

  @override
  String get tasksCreate => 'Criar tarefa';

  @override
  String get tasksSearchHint => 'Buscar pelo título';

  @override
  String get tasksCloseSearch => 'Fechar busca';

  @override
  String get tasksFilterAndSort => 'Filtrar e ordenar';

  @override
  String get tasksNoMatches => 'Nenhuma tarefa com esses filtros.';

  @override
  String get tasksClearFilters => 'Limpar filtros';

  @override
  String get taskKindSimple => 'Simples';

  @override
  String get taskKindStudy => 'Estudo';

  @override
  String get taskKindRoutine => 'Rotina';

  @override
  String get taskKindEvent => 'Evento';

  @override
  String get taskStatusTodo => 'A fazer';

  @override
  String get taskStatusDoing => 'Fazendo';

  @override
  String get taskStatusDone => 'Feita';

  @override
  String get priorityNone => 'Nenhuma';

  @override
  String get priorityLow => 'Baixa';

  @override
  String get priorityMedium => 'Média';

  @override
  String get priorityHigh => 'Alta';

  @override
  String get reminderModeNotification => 'Notificação';

  @override
  String get reminderModeAlarm => 'Alarme';

  @override
  String get reminderModeNotificationHint =>
      'Um aviso discreto, com o som normal.';

  @override
  String get reminderModeAlarmHint =>
      'No celular, toca como despertador: volume alto, sem parar, até você responder. Tem soneca.';

  @override
  String get reminderFullScreenBanner =>
      'Para abrir na tela bloqueada, permita notificações em tela cheia nas configurações do Android.';

  @override
  String get reminderAllowFullScreen => 'Permitir tela cheia';

  @override
  String get fieldTitle => 'Título';

  @override
  String get fieldNotes => 'Notas';

  @override
  String get fieldPriority => 'Prioridade';

  @override
  String get fieldAllDay => 'Dia inteiro';

  @override
  String get fieldStart => 'Início';

  @override
  String get fieldDue => 'Prazo';

  @override
  String get fieldNoDate => 'Sem data';

  @override
  String get fieldRepeat => 'Repetir';

  @override
  String get repeatNo => 'Não repete';

  @override
  String get repeatDaily => 'Todo dia';

  @override
  String get repeatWeekly => 'Semanal';

  @override
  String get repeatEvery => 'A cada';

  @override
  String get fieldAlarm => 'Alarme';

  @override
  String get fieldReminder => 'Lembrete';

  @override
  String get reminderNone => 'Nenhum';

  @override
  String get reminderAtTime => 'Na hora';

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
  String get reminder1Day => '1 dia antes';

  @override
  String get fieldTags => 'Tags';

  @override
  String get tagNew => 'Nova tag';

  @override
  String get fieldIconAndColor => 'Ícone e cor';

  @override
  String get quickDateToday => 'Hoje';

  @override
  String get quickDateTomorrow => 'Amanhã';

  @override
  String get quickDateNextWeek => 'Daqui a uma semana';

  @override
  String get pomodoroFocus => 'Foco';

  @override
  String get pomodoroShortBreak => 'Pausa curta';

  @override
  String get pomodoroLongBreak => 'Pausa longa';

  @override
  String get pomodoroStart => 'Iniciar';

  @override
  String get pomodoroPause => 'Pausar';

  @override
  String get pomodoroResume => 'Retomar';

  @override
  String get pomodoroStop => 'Parar';

  @override
  String get pomodoroNoTask => 'Sem tarefa';

  @override
  String get pomodoroPickTask => 'Tarefa do foco';

  @override
  String get pomodoroPausedSuffix => 'pausado';

  @override
  String get pomodoroFocusDone => 'Foco concluído!';

  @override
  String get pomodoroFocusDoneShort => 'Foco concluído';

  @override
  String pomodoroBreakDone(String kind) {
    return '$kind concluída';
  }

  @override
  String pomodoroNextRunning(String kind) {
    return '$kind em andamento';
  }

  @override
  String pomodoroNextLabel(String kind) {
    return 'Próximo: $kind';
  }

  @override
  String pomodoroStartNext(String kind) {
    return 'Iniciar $kind';
  }

  @override
  String pomodoroCompleteTask(String title) {
    return 'Concluir \"$title\"';
  }

  @override
  String get pomodoroCycleProgress => 'Progresso do ciclo';

  @override
  String get agendaGoToday => 'Ir para hoje';

  @override
  String get agendaGoToDate => 'Ir para a data';

  @override
  String get agendaDay => 'Dia';

  @override
  String get agendaWeek => 'Semana';

  @override
  String get agendaMonth => 'Mês';

  @override
  String get agendaCompletedPomodoros => 'Pomodoros realizados';

  @override
  String get reviewNameLabel => 'Nome';

  @override
  String get statsStartFocus => 'Iniciar foco';

  @override
  String get statsNoFocusGroup => 'Nenhum foco no período.';

  @override
  String get accountTooltip => 'Conta e sincronização';

  @override
  String get accountSyncing => 'Sincronizando';

  @override
  String get accountOffline => 'Sem conexão: sincroniza depois';

  @override
  String get accountPending => 'Alterações a sincronizar';

  @override
  String get accountError => 'Erro na sincronização';

  @override
  String get accountSynced => 'Sincronizado';

  @override
  String get actionClear => 'Limpar';

  @override
  String get actionBack => 'Voltar';

  @override
  String get actionAdd => 'Adicionar';

  @override
  String get actionRename => 'Renomear';

  @override
  String get actionDrag => 'Arrastar';

  @override
  String get tasksEmptyCreated => 'Nenhuma tarefa criada.';

  @override
  String get tasksExpandSubtasks => 'Mostrar subtarefas';

  @override
  String get tasksCollapseSubtasks => 'Recolher subtarefas';

  @override
  String get tasksSortBy => 'Ordenar por';

  @override
  String get tasksSortManual => 'Manual';

  @override
  String get tasksSortDue => 'Prazo';

  @override
  String get tasksSortPriority => 'Prioridade';

  @override
  String get tasksSortNewest => 'Mais recentes';

  @override
  String get tasksSortTitle => 'Título';

  @override
  String get taskLoadOneError => 'Não foi possível carregar a tarefa.';

  @override
  String get taskNotFound => 'Tarefa não encontrada.';

  @override
  String get taskSingular => 'Tarefa';

  @override
  String get subtaskSingular => 'Subtarefa';

  @override
  String subtaskOf(String title) {
    return 'Subtarefa de $title';
  }

  @override
  String get taskChangeStatus => 'Mudar status';

  @override
  String get fieldRecurrence => 'Repetição';

  @override
  String get subtasksSection => 'Subtarefas';

  @override
  String get subtasksAddHint => 'Adicionar subtarefa';

  @override
  String get routineHistory => 'Histórico';

  @override
  String get routineNotCompletedYet => 'Ainda não concluída';

  @override
  String routineStreakDays(int count, String unit) {
    return '$count $unit';
  }

  @override
  String get routineDaySingular => 'dia seguido';

  @override
  String get routineDayPlural => 'dias seguidos';

  @override
  String get routineTimeSingular => 'vez seguida';

  @override
  String get routineTimePlural => 'vezes seguidas';

  @override
  String get routineEnded => 'Rotina encerrada: era a última ocorrência.';

  @override
  String routineNext(String when) {
    return 'Rotina concluída. Próxima: $when.';
  }

  @override
  String taskDeleted(String title) {
    return '\"$title\" excluída';
  }

  @override
  String taskDeletedWithSubtasks(String title, int count) {
    return '\"$title\" e $count subtarefa(s) excluídas';
  }

  @override
  String reminderMinutesBefore(int minutes) {
    return '$minutes min antes';
  }

  @override
  String hubFocusSessions(int count, String unit) {
    return '$count $unit de foco (inclui subtarefas)';
  }

  @override
  String get unitSession => 'sessão';

  @override
  String get unitSessions => 'sessões';

  @override
  String agendaNextTaskIn(String wait) {
    return 'Próxima tarefa em $wait';
  }

  @override
  String get agendaSearchTask => 'Buscar tarefa';

  @override
  String get agendaNoDatedTasks => 'Nenhuma tarefa com data encontrada.';

  @override
  String get agendaAllDayShort => 'sem\nhora';

  @override
  String get agendaRoutineRescheduled =>
      'Rotina reagendada (todas as ocorrências).';

  @override
  String get statsDeletedTask => 'Tarefa excluída';

  @override
  String get statsNoTag => 'Sem tag';

  @override
  String get statsDeletedTag => 'Tag excluída';

  @override
  String get settingsAlarmDiagnostics => 'Diagnóstico de alarmes';

  @override
  String get settingsAlarmDiagnosticsOk => 'Tudo certo para tocar';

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
  String get diagnosticsRefresh => 'Verificar novamente';

  @override
  String get diagnosticsOpenSettings => 'Abrir';

  @override
  String get diagnosticsSummaryOk =>
      'O aparelho está configurado para entregar seus lembretes e alarmes no horário.';

  @override
  String get diagnosticsSummaryIssues =>
      'Alguns ajustes do Android podem impedir ou atrasar seus lembretes.';

  @override
  String get diagNotificationsTitle => 'Notificações do app';

  @override
  String get diagNotificationsOk => 'Permitidas pelo Android.';

  @override
  String get diagNotificationsOff =>
      'Estão desligadas — nenhum lembrete ou alarme vai aparecer.';

  @override
  String get diagRemindersChannelTitle => 'Canal de lembretes';

  @override
  String get diagRemindersChannelOk => 'Som e avisos habilitados.';

  @override
  String get diagRemindersChannelMuted =>
      'O canal está silenciado — notificações comuns não vão tocar.';

  @override
  String get diagAlarmsChannelTitle => 'Canal de alarmes';

  @override
  String get diagAlarmsChannelOk => 'Canal de despertador habilitado.';

  @override
  String get diagAlarmsChannelMuted =>
      'O canal está silenciado — tarefas em modo Alarme não vão tocar.';

  @override
  String get diagExactAlarmsTitle => 'Alarmes exatos';

  @override
  String get diagExactAlarmsOk => 'O app pode agendar no minuto exato.';

  @override
  String get diagExactAlarmsDenied =>
      'Negado — lembretes podem atrasar ou falhar.';

  @override
  String get diagFullScreenTitle => 'Alarmes em tela cheia';

  @override
  String get diagFullScreenOk => 'Pode abrir sobre a tela bloqueada.';

  @override
  String get diagFullScreenDenied =>
      'Sem permissão — o alarme pode não aparecer na tela bloqueada.';

  @override
  String get diagBatteryTitle => 'Otimização de bateria';

  @override
  String get diagBatteryOk => 'Sem restrições em segundo plano.';

  @override
  String get diagBatteryRestricted =>
      'Com restrição — aparelhos (ex.: \"apps em suspensão\" da Samsung) podem atrasar alarmes.';

  @override
  String get formDiagnosticsWarning =>
      'Este lembrete pode não tocar: confira as permissões de notificação e alarme.';

  @override
  String get formDiagnosticsAction => 'Ver diagnóstico';

  @override
  String get actionSnooze => 'Adiar';

  @override
  String get snooze10Min => '10 min';

  @override
  String get snooze1Hour => '1 h';

  @override
  String snoozeTomorrowMorning(String time) {
    return 'Amanhã cedo ($time)';
  }

  @override
  String snoozedUntil(String when) {
    return 'Lembrete adiado para $when.';
  }

  @override
  String get settingsDailySummary => 'Avisar todo dia';

  @override
  String settingsDailySummaryHint(int hour) {
    return 'Avisa sobre tarefas de hoje e atrasadas às ${hour}h';
  }

  @override
  String get settingsDailySummaryOffHint =>
      'Receba um resumo diário de tarefas pendentes';

  @override
  String get settingsHourLabel => 'Horário';

  @override
  String get fieldReminders => 'Lembretes';

  @override
  String get fieldNagIfOverdue => 'Insistir se atrasar';

  @override
  String nagHubDetail(int minutes, int max) {
    return 'A cada $minutes min (até $max×)';
  }

  @override
  String get actionImport => 'Importar';

  @override
  String get cardFront => 'Frente';

  @override
  String get cardBack => 'Verso';

  @override
  String get syncCloudHasData => 'Já existem dados na nuvem';

  @override
  String get syncCloudHasDataOtherAccount =>
      'A nova conta tem um Google Drive diferente, com dados do My Cadence. O que fazer com os dados deste aparelho?';

  @override
  String get syncCloudHasDataThisAccount =>
      'Esta conta já tem dados do My Cadence. O que fazer com os dados deste aparelho?';

  @override
  String get syncUseCloudOnly => 'Usar só os da nuvem';

  @override
  String get syncMerge => 'Juntar';

  @override
  String get syncCloudLoaded =>
      'Dados da nuvem carregados. Uma cópia dos anteriores foi guardada.';

  @override
  String get backupRestoreCopy => 'Restaurar cópia';

  @override
  String get backupDailyCopyHint => 'O app guarda uma cópia por dia';

  @override
  String get syncWithDrive => 'Sincronize com o Google Drive';

  @override
  String get syncDriveExplain =>
      'Seus dados ficam numa pasta privada do app no seu Google Drive, usando o seu espaço. Só este app enxerga essa pasta.';

  @override
  String get syncConnectGoogle => 'Conectar com Google';

  @override
  String get syncNotConfigured =>
      'Login com Google ainda não configurado neste app.';

  @override
  String get syncStatusSyncing => 'Sincronizando…';

  @override
  String get syncStatusOffline => 'Sem conexão. Sincroniza quando voltar.';

  @override
  String get syncStatusPending => 'Alterações a sincronizar';

  @override
  String get syncStatusError => 'Erro ao sincronizar';

  @override
  String syncStatusSyncedAgo(String ago) {
    return 'Sincronizado $ago';
  }

  @override
  String get syncStatusNever => 'Ainda não sincronizado';

  @override
  String get syncAgoNow => 'agora há pouco';

  @override
  String syncAgoMinutes(int count) {
    return 'há $count min';
  }

  @override
  String syncAgoHours(int count) {
    return 'há $count h';
  }

  @override
  String syncAgoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count dias',
      one: 'há 1 dia',
    );
    return '$_temp0';
  }

  @override
  String get syncSignInAgain => 'Entrar novamente';

  @override
  String get syncUseCloudData => 'Usar os dados da nuvem';

  @override
  String get syncNow => 'Sincronizar agora';

  @override
  String get syncAuto => 'Sincronização automática';

  @override
  String get syncAutoHint => 'Ao abrir, ao voltar ao app e após alterações';

  @override
  String get syncSwitchAccount => 'Trocar conta';

  @override
  String get syncDisconnect => 'Desconectar';

  @override
  String get syncDisconnected =>
      'Desconectado. Os dados continuam neste aparelho.';

  @override
  String get syncDeviceName => 'Nome deste aparelho';

  @override
  String get syncLog => 'Log de sync';

  @override
  String get syncLogEmpty => 'Nenhuma sincronização ainda.';

  @override
  String get backupExported => 'Backup exportado.';

  @override
  String get backupNoCopies => 'Nenhuma cópia guardada ainda.';

  @override
  String get backupReplaceAllQuestion => 'Substituir tudo?';

  @override
  String get backupReplaceWarning =>
      'Os dados deste aparelho serão trocados pelos do arquivo. Antes, uma cópia dos dados atuais fica guardada no app.';

  @override
  String get backupReplace => 'Substituir';

  @override
  String get backupReplaced =>
      'Dados substituídos. Uma cópia dos anteriores foi guardada.';

  @override
  String get backupNothingNew => 'Nada novo no arquivo.';

  @override
  String backupMerged(int inserted, int updated, int deleted) {
    return 'Backup mesclado: $inserted novos, $updated atualizados, $deleted excluídos.';
  }

  @override
  String get backupImportTitle => 'Importar backup';

  @override
  String backupFrom(String when) {
    return 'De $when';
  }

  @override
  String countTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarefas',
      one: '1 tarefa',
    );
    return '$_temp0';
  }

  @override
  String get backupMerge => 'Mesclar';

  @override
  String get backupMergeHint =>
      'Junta com os dados deste aparelho. Nada é apagado.';

  @override
  String get backupReplaceAll => 'Substituir tudo';

  @override
  String get backupReplaceAllHint =>
      'Troca os dados deste aparelho pelos do arquivo.';

  @override
  String get pickerIcon => 'Ícone';

  @override
  String get pickerColor => 'Cor';

  @override
  String get pickerUseDefault => 'Usar padrão';

  @override
  String get pickerColorSection => 'Cor';

  @override
  String get pickerSearchIcon => 'Buscar ícone';

  @override
  String get actionApply => 'Aplicar';

  @override
  String timelineFocus(String range) {
    return 'Foco $range';
  }

  @override
  String get fieldWhen => 'Quando';

  @override
  String get repeatStarts => 'Começa';

  @override
  String get repeatEnds => 'Termina';

  @override
  String get remindersNeedDate =>
      'Escolha um dia em Quando para poder receber avisos.';

  @override
  String reminderOnTheDay(int hour) {
    return 'No dia, às ${hour}h';
  }

  @override
  String reminderDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias antes',
      one: '1 dia antes',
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
    return 'Na primeira vez: $when.';
  }

  @override
  String get manualTimeLog => 'Registrar tempo';

  @override
  String get manualTimeTitle => 'Registrar tempo feito';

  @override
  String get manualTimeHint =>
      'Para quando você trabalhou sem o pomodoro. Conta no tempo de foco e nas métricas, mas não como pomodoro concluído.';

  @override
  String get manualTimeHours => 'Horas';

  @override
  String get manualTimeMinutes => 'Minutos';

  @override
  String get manualTimeDay => 'Dia';

  @override
  String get manualTimeStart => 'Começou às';

  @override
  String manualTimeSaved(String duration) {
    return '$duration registrados.';
  }

  @override
  String get manualTimeEntries => 'Registros manuais';

  @override
  String get manualTimeDelete => 'Excluir registro';

  @override
  String get taskStatusPaused => 'Pausada';

  @override
  String get rescheduleAction => 'Reagendar';

  @override
  String get rescheduleChoose => 'Escolher data';

  @override
  String rescheduledTo(String date) {
    return 'Reagendada para $date.';
  }

  @override
  String get rescheduleResumesHint =>
      'Reagendar também retoma a tarefa pausada.';

  @override
  String get pausedBanner =>
      'Pausada: não aparece no Hoje, nos atrasados nem nos lembretes até ser retomada.';

  @override
  String get actionResume => 'Retomar';

  @override
  String get fieldEstimatedTime => 'Tempo previsto';

  @override
  String get quickAddHint => 'O que precisa fazer?';

  @override
  String get searchAllTooltip => 'Buscar tarefas';

  @override
  String get searchHint => 'Buscar tarefas';

  @override
  String get searchIntro =>
      'Digite ao menos 2 letras. A busca olha o título e as notas das tarefas.';

  @override
  String get searchNoResults => 'Nada encontrado.';

  @override
  String get searchClear => 'Limpar';

  @override
  String get weekReviewTitle => 'Revisão da semana';

  @override
  String get weekPrevious => 'Semana anterior';

  @override
  String get weekNext => 'Próxima semana';

  @override
  String get weekCompleted => 'Concluídas';

  @override
  String get weekRoutines => 'Rotinas cumpridas';

  @override
  String get weekFocus => 'Foco';

  @override
  String get weekByTag => 'Tempo por tag';

  @override
  String get weekNoFocus => 'Sem tempo de foco nesta semana.';

  @override
  String get weekOverdue => 'Ficou para trás';

  @override
  String get weekNoOverdue => 'Nada atrasado. Boa!';

  @override
  String get weekAllToToday => 'Todas para hoje';

  @override
  String weekMovedToToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarefas movidas para hoje.',
      one: '1 tarefa movida para hoje.',
    );
    return '$_temp0';
  }

  @override
  String get weekNoCompleted => 'Nenhuma tarefa concluída nesta semana.';

  @override
  String get templateSave => 'Salvar como modelo';

  @override
  String get templateName => 'Nome do modelo';

  @override
  String templateSaved(String name) {
    return 'Modelo \"$name\" salvo.';
  }

  @override
  String get templateUse => 'Modelo';

  @override
  String get templatePickTitle => 'Criar a partir de um modelo';

  @override
  String get templatePickHint =>
      'A tarefa é criada com tags, aparência, estimativa, lembretes e subtarefas do modelo; depois escolha as datas.';

  @override
  String get templateDelete => 'Excluir modelo';

  @override
  String templateSubtasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subtarefas',
      one: '1 subtarefa',
      zero: 'sem subtarefas',
    );
    return '$_temp0';
  }

  @override
  String get weekReviewShort => 'Semana';

  @override
  String get navTags => 'Tags';

  @override
  String get tagEdit => 'Editar tag';

  @override
  String get tagOptions => 'Opções da tag';

  @override
  String get tagDuplicateError => 'Já existe uma tag com esse nome.';

  @override
  String get tagsEmpty => 'Nenhuma tag criada ainda.';

  @override
  String get tagsLoadError => 'Não foi possível carregar as tags.';

  @override
  String tagTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarefas',
      one: '1 tarefa',
      zero: 'Nenhuma tarefa',
    );
    return '$_temp0';
  }

  @override
  String tagDeleteTitle(String name) {
    return 'Excluir \"$name\"?';
  }

  @override
  String get tagDeleteUnusedMessage => 'Nenhuma tarefa usa esta tag.';

  @override
  String tagDeleteUsedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta tag está em $count tarefas; elas perdem a tag.',
      one: 'Esta tag está em 1 tarefa; ela perde a tag.',
    );
    return '$_temp0';
  }

  @override
  String tagDeleted(String name) {
    return 'Tag \"$name\" excluída.';
  }

  @override
  String get tagViewTasks => 'Ver tarefas';

  @override
  String get navTrash => 'Lixeira';

  @override
  String get trashHint =>
      'Itens excluídos ficam disponíveis aqui para restaurar.';

  @override
  String get trashEmpty => 'A lixeira está vazia.';

  @override
  String get trashFilterAll => 'Tudo';

  @override
  String get trashKindTask => 'Tarefa';

  @override
  String get trashKindTag => 'Tag';

  @override
  String get trashRestore => 'Restaurar';

  @override
  String trashRestored(String title) {
    return '\"$title\" restaurado.';
  }

  @override
  String get repeatSkipMissed => 'Pular os dias perdidos';

  @override
  String get repeatSkipMissedHint => 'Não acumula tarefas atrasadas';

  @override
  String routineMissedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count não concluídas',
      one: '1 não concluída',
    );
    return '$_temp0';
  }

  @override
  String get routineMarkAsDone => 'Marcar como concluída';

  @override
  String get routineMissedDialogTitle => 'Ocorrência não concluída';

  @override
  String routineMissedDialogBody(String title) {
    return '\"$title\" não foi concluída neste dia. Você pode marcá-la como concluída ou abrir a tarefa.';
  }

  @override
  String get routineOpenTask => 'Abrir tarefa';

  @override
  String routineDoneCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count concluídas',
      one: '1 concluída',
    );
    return '$_temp0';
  }

  @override
  String get routineHistorySearchHint => 'Buscar por dia (ex.: 26/11 ou qui)';

  @override
  String get routineHistoryPickDate => 'Filtrar por data';

  @override
  String routineHistoryFilterAll(int count) {
    return 'Todos ($count)';
  }

  @override
  String routineHistoryFilterDone(int count) {
    return 'Concluídas ($count)';
  }

  @override
  String routineHistoryFilterMissed(int count) {
    return 'Não concluídas ($count)';
  }

  @override
  String get routineHistoryEmpty => 'Nenhuma ocorrência registrada ainda.';

  @override
  String get routineHistoryNoMatches =>
      'Nenhum dia encontrado para esse filtro.';

  @override
  String get routineStatusDone => 'Concluída';

  @override
  String get routineStatusMissed => 'Não concluída';

  @override
  String get routineMarkAsMissed => 'Marcar como não concluída';

  @override
  String get shareReceiveTitle => 'Salvar no Cadence';

  @override
  String get shareSavedTask => 'Tarefa salva.';

  @override
  String get settingsDailyFocusGoal => 'Meta de foco por dia';

  @override
  String get settingsDailyGoalOff => 'Desativada';

  @override
  String get dailyGoalFocusToday => 'Foco hoje';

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
  String get notesHint => 'Notas ou links';

  @override
  String get fieldRemind => 'Lembrar';

  @override
  String get actionDone => 'Pronto';

  @override
  String get actionChoose => 'Escolher';

  @override
  String get whenNextMonday => 'Próxima segunda';

  @override
  String get whenOtherDate => 'Outra data';

  @override
  String get allDayHint => 'Sem hora marcada';

  @override
  String get whenNoEnd => 'Sem fim';

  @override
  String get whenSpanStart => 'Início em outro dia';

  @override
  String get whenNoDateSentence => 'Fica sem data, na lista de tarefas.';

  @override
  String whenAllDaySentence(String when) {
    return '$when, o dia inteiro.';
  }

  @override
  String whenAtSentence(String when, String time) {
    return '$when às $time.';
  }

  @override
  String get repeatWorkdays => 'Dias úteis';

  @override
  String repeatEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '1 dia',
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
  String get repeatHasEnd => 'Tem data para acabar';

  @override
  String get repeatEndsOff => 'Repete até você parar';

  @override
  String repeatEndsOn(String date) {
    return 'Termina em $date';
  }

  @override
  String get repeatOnce => 'Acontece uma vez só.';

  @override
  String repeatUpcoming(String dates) {
    return 'Próximas: $dates.';
  }

  @override
  String repeatUpcomingAt(String dates, String time) {
    return 'Próximas: $dates, às $time.';
  }

  @override
  String get remindAgainEvery => 'Se eu não concluir, avisar de novo a cada';

  @override
  String get remindAgainNo => 'Não';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String get reminderSameDay => 'No dia';

  @override
  String get remindersNone => 'Sem aviso';

  @override
  String get remindersNoneSentence => 'Nenhum aviso para esta tarefa.';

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
  String get tagsNoneSelected => 'Nenhuma';

  @override
  String get estimateOther => 'Outro tempo';

  @override
  String get statsPeriodWeek => 'Semana';

  @override
  String get statsPeriodMonth => 'Mês';

  @override
  String get statsPeriodHalfYear => '6 meses';

  @override
  String get statsFocusWeek => 'Foco nesta semana';

  @override
  String get statsFocusMonth => 'Foco neste mês';

  @override
  String get statsFocusHalfYear => 'Foco nos últimos 6 meses';

  @override
  String get statsPreviousWeek => 'na semana passada';

  @override
  String get statsPreviousMonth => 'no mês passado';

  @override
  String get statsPreviousHalfYear => 'nos 6 meses anteriores';

  @override
  String statsGoalLine(String goal, int done, int days) {
    return 'A linha é sua meta de $goal por dia: batida em $done de $days dias.';
  }

  @override
  String get statsWhereTime => 'Onde foi o tempo';

  @override
  String get statsByTask => 'Por tarefa';

  @override
  String get statsByTag => 'Por tag';

  @override
  String get statsOthers => 'Outros';

  @override
  String get statsRoutines => 'Rotinas';

  @override
  String statsRoutineOf(int done, int total) {
    return '$done de $total';
  }

  @override
  String get statsRoutineLegend =>
      'Cheio é feito, vermelho é perdido, contorno é o que ainda vem.';

  @override
  String get statsNoRoutines => 'Nenhuma rotina neste período.';

  @override
  String get statsPlannedDone => 'Previsto e realizado';

  @override
  String statsTook(String done, String planned) {
    return 'levou $done, previsto $planned';
  }

  @override
  String get statsPlannedLegend => 'O traço marca o tempo previsto.';

  @override
  String get statsNoPlanned =>
      'Nenhuma tarefa com tempo previsto teve foco neste período.';

  @override
  String todayProgress(int done, int total, int left) {
    return '$done de $total feitas, faltam $left';
  }

  @override
  String get todayAllDone => 'Tudo feito por hoje';

  @override
  String get tasksOpen => 'Abertas';

  @override
  String get tasksDone => 'Feitas';

  @override
  String get tasksUpcoming => 'Próximos dias';

  @override
  String get tasksPausedGroup => 'Pausadas';

  @override
  String get tasksNoRoutines => 'Nenhuma rotina ainda.';

  @override
  String get tasksNoneDone => 'Nenhuma tarefa feita ainda.';

  @override
  String taskSubtasksOf(int done, int total) {
    return '$done de $total subtarefas';
  }

  @override
  String taskExpected(String time) {
    return '$time previsto';
  }

  @override
  String taskPriorityMeta(String label) {
    return 'prioridade $label';
  }

  @override
  String pomodoroFocusOf(int n, int total) {
    return 'Foco $n de $total';
  }

  @override
  String pomodoroEndsAt(String time) {
    return 'termina às $time';
  }

  @override
  String pomodoroSkipTo(String kind) {
    return 'Pular para $kind';
  }

  @override
  String taskFocused(String time) {
    return '$time de foco';
  }

  @override
  String taskUntil(String time) {
    return 'até $time';
  }

  @override
  String whenFromToSentence(String when, String from, String to) {
    return '$when, das $from às $to.';
  }

  @override
  String get settingsThemeAndColor => 'Tema e cor';

  @override
  String settingsMinutes(int count) {
    return '$count min';
  }

  @override
  String get settingsFocusSection => 'Tarefas e foco';

  @override
  String settingsPomodoroSummary(int focus, int pause) {
    return '$focus min de foco, $pause de pausa';
  }

  @override
  String get settingsReminders => 'Lembretes';

  @override
  String settingsRemindersSummary(int hour, String summary) {
    return 'Dia inteiro às ${hour}h, resumo diário $summary';
  }

  @override
  String settingsSummaryAt(int hour) {
    return 'às ${hour}h';
  }

  @override
  String get settingsSummaryOff => 'desligado';

  @override
  String get accountConnect => 'Conectar conta';

  @override
  String get accountConnectHint => 'Seus dados só estão neste aparelho';

  @override
  String get syncDeviceSection => 'Este aparelho';

  @override
  String get settingsBehavior => 'Comportamento';

  @override
  String get insightTitleWeek => 'Sua semana até aqui';

  @override
  String get insightTitleMonth => 'Seu mês até aqui';

  @override
  String get insightTitleHalfYear => 'Seus últimos 6 meses';

  @override
  String get insightMore => 'Conte mais';

  @override
  String get insightWeek => 'a semana';

  @override
  String get insightMonth => 'o mês';

  @override
  String insightFocusUpA(String total, String diff, String period) {
    return 'Você focou $total, $diff a mais que $period até aqui.';
  }

  @override
  String insightFocusUpB(String total, String diff, String period) {
    return 'Bom ritmo: $total de foco, $diff a mais que $period até aqui.';
  }

  @override
  String insightFocusDownA(String total, String diff, String period) {
    return 'Você focou $total, $diff a menos que $period até aqui.';
  }

  @override
  String insightFocusDownB(String total, String diff, String period) {
    return 'Um pouco mais leve: $total de foco, $diff a menos que $period até aqui.';
  }

  @override
  String insightFocusSame(String total, String period) {
    return 'Você focou $total, praticamente o mesmo que $period até aqui.';
  }

  @override
  String insightFocusOnly(String total) {
    return 'Você focou $total até aqui.';
  }

  @override
  String insightDoneOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Você concluiu $count tarefas.',
      one: 'Você concluiu 1 tarefa.',
    );
    return '$_temp0';
  }

  @override
  String insightDoneUp(int count, int diff, String period) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Você concluiu $count tarefas',
      one: 'Você concluiu 1 tarefa',
    );
    return '$_temp0, $diff a mais que $period até aqui.';
  }

  @override
  String insightDoneDown(int count, int diff, String period) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Você concluiu $count tarefas',
      one: 'Você concluiu 1 tarefa',
    );
    return '$_temp0, $diff a menos que $period até aqui.';
  }

  @override
  String get insightEmpty =>
      'Ainda tenho pouco para contar. Comece um foco ou conclua uma tarefa e eu mostro o que mudou.';

  @override
  String insightLeadA(String tag, String time) {
    return 'Quem puxou foi $tag, com $time.';
  }

  @override
  String insightLeadB(String tag, String time) {
    return '$tag ficou na frente, com $time.';
  }

  @override
  String insightLeadChanged(String tag, String other, String time) {
    return '$tag passou $other e agora lidera, com $time.';
  }

  @override
  String insightTagUp(String tag, String diff, String period) {
    return '$tag ganhou $diff a mais que $period.';
  }

  @override
  String insightTagDown(String tag, String before, String time) {
    return '$tag caiu de $before para $time.';
  }

  @override
  String insightTagGone(String tag, String before, String period) {
    return '$tag teve $before $period e nada até agora.';
  }

  @override
  String insightProjection(
    String span,
    String time,
    String before,
    String period,
  ) {
    return 'Nesse ritmo, $span fecha em cerca de $time, contra $before $period.';
  }

  @override
  String insightGoalLeft(String time) {
    return 'Faltam $time para a meta de hoje.';
  }

  @override
  String get insightGoalDone => 'A meta de hoje já está batida.';

  @override
  String insightEstimateOver(int percent) {
    return 'Suas tarefas levam $percent% a mais que o previsto. Vale prever um tempo maior.';
  }

  @override
  String insightEstimateOverTag(String tag, int percent) {
    return 'Em $tag, as tarefas levam $percent% a mais que o previsto. Vale prever um tempo maior.';
  }

  @override
  String insightEstimateUnder(int percent) {
    return 'Suas tarefas levam $percent% a menos que o previsto. Dá para prever um tempo menor.';
  }

  @override
  String insightEstimateUnderTag(String tag, int percent) {
    return 'Em $tag, as tarefas levam $percent% a menos que o previsto. Dá para prever um tempo menor.';
  }

  @override
  String insightRoutinePerfect(String task, int count) {
    return '$task está em dia: $count de $count.';
  }

  @override
  String insightRoutineMissed(String task, int missed, int total) {
    return '$task ficou para trás em $missed de $total dias.';
  }

  @override
  String insightRoutineWeekday(String task, String weekday) {
    return 'O dia mais difícil de $task é $weekday.';
  }

  @override
  String insightDayPart(String part, int percent) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'morning': 'de manhã',
      'afternoon': 'à tarde',
      'other': 'à noite',
    });
    return 'Seu foco acontece mais $_temp0: $percent% do tempo.';
  }

  @override
  String insightOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarefas passaram do prazo há mais de uma semana.',
      one: '1 tarefa passou do prazo há mais de uma semana.',
    );
    return '$_temp0';
  }

  @override
  String get settingsSummarySection => 'Resumo diário';

  @override
  String syncStatusReceivedAgo(String ago) {
    return 'Recebido $ago · só recebendo';
  }

  @override
  String get syncSend => 'Enviar alterações deste computador';

  @override
  String get syncSendHint =>
      'Desligado, este computador só recebe: nada na nuvem muda por aqui';

  @override
  String get syncOpenBrowserAgain => 'Abrir o navegador de novo';

  @override
  String get syncFinishInBrowser =>
      'Termine o login no navegador e volte para cá.';

  @override
  String get desktopSection => 'Neste computador';

  @override
  String get desktopKeepInTray => 'Continuar na barra ao fechar';

  @override
  String get desktopKeepInTrayHint =>
      'Fechar a janela só esconde: o Pomodoro e os lembretes continuam';

  @override
  String get desktopReminders => 'Lembretes de tarefas';

  @override
  String get desktopRemindersHint => 'Desligue se o celular já avisa';

  @override
  String get desktopOpen => 'Abrir o Cadence';

  @override
  String get desktopQuit => 'Sair';

  @override
  String get desktopSnooze10 => 'Adiar 10 min';

  @override
  String trayRunning(String kind, int minutes) {
    return '$kind · faltam $minutes min';
  }

  @override
  String trayStart(String kind) {
    return 'Iniciar $kind';
  }

  @override
  String get trayNoTasks => 'Nada em aberto para hoje';

  @override
  String trayTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarefas abertas hoje',
      one: '1 tarefa aberta hoje',
    );
    return '$_temp0';
  }

  @override
  String hubFocusOf(String estimated) {
    return 'de $estimated previstos';
  }

  @override
  String hubRoutineDone(int done, int total) {
    return '$done de $total feitas';
  }

  @override
  String get insightBehindTitle => 'O que ficou para trás';

  @override
  String insightMissedTotal(int missed, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      missed,
      locale: localeName,
      other: '$missed de $total tarefas previstas até aqui ficaram sem fazer.',
      one: '1 de $total tarefas previstas até aqui ficou sem fazer.',
    );
    return '$_temp0';
  }

  @override
  String insightMissedTasks(String names) {
    return 'Passou do dia: $names.';
  }

  @override
  String insightMissedTasksMore(String names, int count) {
    return 'Passou do dia: $names e mais $count.';
  }

  @override
  String get statsFocus => 'Foco';

  @override
  String get statsDone => 'Feitas';

  @override
  String get statsNotDone => 'Não feitas';

  @override
  String get statsNoFocus => 'Nenhum foco registrado no período.';

  @override
  String manualTimeAlready(String time) {
    return 'já registrado, às $time';
  }

  @override
  String insightMissedTags(String tags) {
    return 'Você deixou de fazer tarefas de $tags.';
  }

  @override
  String remindSentence(String what) {
    return 'Lembrete: $what.';
  }

  @override
  String get googleCalendarTitle => 'Sincronizar Google Agenda';

  @override
  String get googleCalendarOff => 'Desligado';

  @override
  String googleCalendarShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agendas à mostra',
      one: '1 agenda à mostra',
      zero: 'Nenhuma agenda à mostra',
    );
    return '$_temp0';
  }

  @override
  String get googleCalendarSwitchHint =>
      'Mostra os eventos do Google na Agenda';

  @override
  String get googleCalendarNotice =>
      'É só para ver. Nada é criado, mudado ou apagado no seu Google Agenda, e suas tarefas não são enviadas para lá.';

  @override
  String get googleCalendarNeedsAccount =>
      'Conecte sua conta Google para poder ligar.';

  @override
  String get googleCalendarCalendars => 'Agendas à mostra';

  @override
  String googleCalendarUpdated(String when) {
    return 'Atualizado: $when';
  }

  @override
  String get googleCalendarLoading => 'Buscando os eventos…';

  @override
  String get googleCalendarWaiting => 'Autorize na janela do Google que abriu.';

  @override
  String get googleCalendarRefresh => 'Atualizar agora';

  @override
  String get googleCalendarAuthorize => 'Autorizar de novo';

  @override
  String get googleCalendarOffline =>
      'Sem internet. Continua mostrando o que já foi buscado.';

  @override
  String get googleCalendarUnauthorized =>
      'O Google pediu a permissão de novo.';

  @override
  String get googleCalendarNotEnabled =>
      'O acesso ao Google Agenda ainda não foi ativado no projeto do Google deste app.';

  @override
  String get googleCalendarFailed =>
      'O Google não respondeu como esperado. Tente de novo mais tarde.';

  @override
  String get googleEventUntitled => 'Ocupado';

  @override
  String get googleEventReadOnly =>
      'Evento do Google Agenda, só para consulta.';

  @override
  String get googleEventLocation => 'Local';

  @override
  String get googleEventImport => 'Importar para o Cadence';

  @override
  String get googleEventBecomesTask =>
      'Vira uma tarefa com o mesmo dia e horário.';

  @override
  String googleEventBecomesRoutine(String rule) {
    return 'Vira uma tarefa com repetição ($rule).';
  }

  @override
  String get googleEventOnlyThisDate =>
      'O Cadence não consegue repetir como este evento. Só esta data será importada.';

  @override
  String get googleEventReadingRepeat => 'Vendo como ele se repete…';

  @override
  String get googleEventRepeatFailed =>
      'Não deu para ver como ele se repete. Confira a internet e abra o evento de novo.';

  @override
  String googleBusy(String title, String start, String end) {
    return 'Nesse horário você já tem $title, das $start às $end.';
  }

  @override
  String googleBusyMore(int count, String title, String start, String end) {
    return 'Nesse horário você já tem $title, das $start às $end, e mais $count.';
  }

  @override
  String get repeatMonthly => 'Mensal';

  @override
  String repeatEveryMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '1 mês',
    );
    return '$_temp0';
  }

  @override
  String get googleCalendarName => 'Google Agenda';

  @override
  String get repeatNever => 'Nunca';

  @override
  String get agendaOpenDay => 'Abrir o dia';

  @override
  String get agendaEmptyDay => 'Nada neste dia.';

  @override
  String agendaUntimed(int count) {
    return 'Sem horário · $count';
  }

  @override
  String agendaUntimedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens sem horário',
      one: '1 item sem horário',
    );
    return '$_temp0';
  }

  @override
  String agendaDayItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens',
      one: '1 item',
      zero: 'nada marcado',
    );
    return '$_temp0';
  }
}
