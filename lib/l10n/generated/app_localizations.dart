import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('pt'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In pt, this message translates to:
  /// **'My Cadence'**
  String get appTitle;

  /// No description provided for @navTasks.
  ///
  /// In pt, this message translates to:
  /// **'Tarefas'**
  String get navTasks;

  /// No description provided for @navAgenda.
  ///
  /// In pt, this message translates to:
  /// **'Agenda'**
  String get navAgenda;

  /// No description provided for @navPomodoro.
  ///
  /// In pt, this message translates to:
  /// **'Pomodoro'**
  String get navPomodoro;

  /// No description provided for @navStats.
  ///
  /// In pt, this message translates to:
  /// **'Métricas'**
  String get navStats;

  /// No description provided for @navSettings.
  ///
  /// In pt, this message translates to:
  /// **'Ajustes'**
  String get navSettings;

  /// No description provided for @navComponents.
  ///
  /// In pt, this message translates to:
  /// **'Componentes'**
  String get navComponents;

  /// No description provided for @actionSave.
  ///
  /// In pt, this message translates to:
  /// **'Salvar'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get actionCancel;

  /// No description provided for @actionCreate.
  ///
  /// In pt, this message translates to:
  /// **'Criar'**
  String get actionCreate;

  /// No description provided for @actionEdit.
  ///
  /// In pt, this message translates to:
  /// **'Editar'**
  String get actionEdit;

  /// No description provided for @actionDelete.
  ///
  /// In pt, this message translates to:
  /// **'Excluir'**
  String get actionDelete;

  /// No description provided for @actionUndo.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer'**
  String get actionUndo;

  /// No description provided for @actionClose.
  ///
  /// In pt, this message translates to:
  /// **'Fechar'**
  String get actionClose;

  /// No description provided for @actionSearch.
  ///
  /// In pt, this message translates to:
  /// **'Buscar'**
  String get actionSearch;

  /// No description provided for @actionComplete.
  ///
  /// In pt, this message translates to:
  /// **'Concluir'**
  String get actionComplete;

  /// No description provided for @actionReopen.
  ///
  /// In pt, this message translates to:
  /// **'Reabrir'**
  String get actionReopen;

  /// No description provided for @actionDismiss.
  ///
  /// In pt, this message translates to:
  /// **'Dispensar'**
  String get actionDismiss;

  /// No description provided for @actionDownload.
  ///
  /// In pt, this message translates to:
  /// **'Baixar'**
  String get actionDownload;

  /// No description provided for @actionMoreOptions.
  ///
  /// In pt, this message translates to:
  /// **'Mais opções'**
  String get actionMoreOptions;

  /// No description provided for @actionDecrease.
  ///
  /// In pt, this message translates to:
  /// **'Diminuir'**
  String get actionDecrease;

  /// No description provided for @actionIncrease.
  ///
  /// In pt, this message translates to:
  /// **'Aumentar'**
  String get actionIncrease;

  /// No description provided for @settingsAppearance.
  ///
  /// In pt, this message translates to:
  /// **'Aparência'**
  String get settingsAppearance;

  /// No description provided for @themeAutomatic.
  ///
  /// In pt, this message translates to:
  /// **'Automático'**
  String get themeAutomatic;

  /// No description provided for @themeLight.
  ///
  /// In pt, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In pt, this message translates to:
  /// **'Escuro'**
  String get themeDark;

  /// No description provided for @settingsColor.
  ///
  /// In pt, this message translates to:
  /// **'Cor'**
  String get settingsColor;

  /// No description provided for @accentBlue.
  ///
  /// In pt, this message translates to:
  /// **'Azul gelo'**
  String get accentBlue;

  /// No description provided for @accentYellow.
  ///
  /// In pt, this message translates to:
  /// **'Dourado'**
  String get accentYellow;

  /// No description provided for @accentPink.
  ///
  /// In pt, this message translates to:
  /// **'Rosa'**
  String get accentPink;

  /// No description provided for @accentViolet.
  ///
  /// In pt, this message translates to:
  /// **'Lavanda'**
  String get accentViolet;

  /// No description provided for @accentOrange.
  ///
  /// In pt, this message translates to:
  /// **'Coral'**
  String get accentOrange;

  /// No description provided for @accentGreen.
  ///
  /// In pt, this message translates to:
  /// **'Menta'**
  String get accentGreen;

  /// No description provided for @settingsLightsOut.
  ///
  /// In pt, this message translates to:
  /// **'Lights out (alto contraste)'**
  String get settingsLightsOut;

  /// No description provided for @settingsLightsOutHintDark.
  ///
  /// In pt, this message translates to:
  /// **'Preto puro (OLED) e texto em alto contraste no modo escuro'**
  String get settingsLightsOutHintDark;

  /// No description provided for @settingsLightsOutHintLight.
  ///
  /// In pt, this message translates to:
  /// **'Usado no modo escuro ou automático (preto puro e alto contraste)'**
  String get settingsLightsOutHintLight;

  /// No description provided for @settingsLanguage.
  ///
  /// In pt, this message translates to:
  /// **'Idioma'**
  String get settingsLanguage;

  /// No description provided for @languageAutomatic.
  ///
  /// In pt, this message translates to:
  /// **'Automático (celular)'**
  String get languageAutomatic;

  /// No description provided for @settingsNavBar.
  ///
  /// In pt, this message translates to:
  /// **'Barra de navegação'**
  String get settingsNavBar;

  /// No description provided for @navBarPreviewDetail.
  ///
  /// In pt, this message translates to:
  /// **'{count} de {max} abas'**
  String navBarPreviewDetail(int count, int max);

  /// No description provided for @navBarHelper.
  ///
  /// In pt, this message translates to:
  /// **'A primeira aba abre com o app. As telas fora da barra continuam no menu lateral.'**
  String get navBarHelper;

  /// No description provided for @navBarInBar.
  ///
  /// In pt, this message translates to:
  /// **'Na barra'**
  String get navBarInBar;

  /// No description provided for @navBarInDrawer.
  ///
  /// In pt, this message translates to:
  /// **'No menu lateral'**
  String get navBarInDrawer;

  /// No description provided for @navBarInitialTab.
  ///
  /// In pt, this message translates to:
  /// **'Aba inicial'**
  String get navBarInitialTab;

  /// No description provided for @navBarInitialTabMin.
  ///
  /// In pt, this message translates to:
  /// **'Aba inicial · mínimo de {min} abas'**
  String navBarInitialTabMin(int min);

  /// No description provided for @navBarMinLimit.
  ///
  /// In pt, this message translates to:
  /// **'Mínimo de {min} abas na barra'**
  String navBarMinLimit(int min);

  /// No description provided for @navBarDrawerHint.
  ///
  /// In pt, this message translates to:
  /// **'Acessível pelo menu lateral'**
  String get navBarDrawerHint;

  /// No description provided for @navBarRestoreDefault.
  ///
  /// In pt, this message translates to:
  /// **'Restaurar padrão'**
  String get navBarRestoreDefault;

  /// No description provided for @navBarDragSemantics.
  ///
  /// In pt, this message translates to:
  /// **'Arrastar {label}'**
  String navBarDragSemantics(String label);

  /// No description provided for @settingsPomodoro.
  ///
  /// In pt, this message translates to:
  /// **'Pomodoro'**
  String get settingsPomodoro;

  /// No description provided for @settingsFocusMinutes.
  ///
  /// In pt, this message translates to:
  /// **'Foco'**
  String get settingsFocusMinutes;

  /// No description provided for @settingsShortBreakMinutes.
  ///
  /// In pt, this message translates to:
  /// **'Pausa curta'**
  String get settingsShortBreakMinutes;

  /// No description provided for @settingsLongBreakMinutes.
  ///
  /// In pt, this message translates to:
  /// **'Pausa longa'**
  String get settingsLongBreakMinutes;

  /// No description provided for @settingsLongBreakEvery.
  ///
  /// In pt, this message translates to:
  /// **'Pausa longa a cada'**
  String get settingsLongBreakEvery;

  /// No description provided for @settingsLongBreakEveryDetail.
  ///
  /// In pt, this message translates to:
  /// **'{count} focos'**
  String settingsLongBreakEveryDetail(int count);

  /// No description provided for @settingsAutoStartBreaks.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar pausas sozinho'**
  String get settingsAutoStartBreaks;

  /// No description provided for @settingsAutoStartBreaksHint.
  ///
  /// In pt, this message translates to:
  /// **'Ao fim do foco, a pausa começa automaticamente'**
  String get settingsAutoStartBreaksHint;

  /// No description provided for @settingsSoundOnEnd.
  ///
  /// In pt, this message translates to:
  /// **'Som ao terminar'**
  String get settingsSoundOnEnd;

  /// No description provided for @settingsVibrateOnEnd.
  ///
  /// In pt, this message translates to:
  /// **'Vibrar ao terminar'**
  String get settingsVibrateOnEnd;

  /// No description provided for @settingsKeepScreenOn.
  ///
  /// In pt, this message translates to:
  /// **'Manter a tela ligada'**
  String get settingsKeepScreenOn;

  /// No description provided for @settingsKeepScreenOnHint.
  ///
  /// In pt, this message translates to:
  /// **'Enquanto a tela do pomodoro estiver aberta'**
  String get settingsKeepScreenOnHint;

  /// No description provided for @settingsAllDayReminder.
  ///
  /// In pt, this message translates to:
  /// **'Dia inteiro'**
  String get settingsAllDayReminder;

  /// No description provided for @settingsAllDayReminderHint.
  ///
  /// In pt, this message translates to:
  /// **'Tarefas sem hora lembram às {hour}h (menos a antecedência escolhida)'**
  String settingsAllDayReminderHint(int hour);

  /// No description provided for @settingsBackup.
  ///
  /// In pt, this message translates to:
  /// **'Backup'**
  String get settingsBackup;

  /// No description provided for @settingsExportJson.
  ///
  /// In pt, this message translates to:
  /// **'Exportar JSON'**
  String get settingsExportJson;

  /// No description provided for @settingsExportJsonHint.
  ///
  /// In pt, this message translates to:
  /// **'Todos os dados num arquivo'**
  String get settingsExportJsonHint;

  /// No description provided for @settingsImportJson.
  ///
  /// In pt, this message translates to:
  /// **'Importar JSON'**
  String get settingsImportJson;

  /// No description provided for @settingsImportJsonHint.
  ///
  /// In pt, this message translates to:
  /// **'Mesclar ou substituir pelos dados de um backup'**
  String get settingsImportJsonHint;

  /// No description provided for @settingsUpdates.
  ///
  /// In pt, this message translates to:
  /// **'Atualizações'**
  String get settingsUpdates;

  /// No description provided for @updateVersion.
  ///
  /// In pt, this message translates to:
  /// **'Versão {version}'**
  String updateVersion(String version);

  /// No description provided for @updateIdle.
  ///
  /// In pt, this message translates to:
  /// **'Toque para procurar uma versão nova'**
  String get updateIdle;

  /// No description provided for @updateChecking.
  ///
  /// In pt, this message translates to:
  /// **'Verificando…'**
  String get updateChecking;

  /// No description provided for @updateUpToDate.
  ///
  /// In pt, this message translates to:
  /// **'Você está na versão mais recente'**
  String get updateUpToDate;

  /// No description provided for @updateAvailable.
  ///
  /// In pt, this message translates to:
  /// **'Versão {version} disponível'**
  String updateAvailable(String version);

  /// No description provided for @updateError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível verificar. Tente de novo.'**
  String get updateError;

  /// No description provided for @todayOverdue.
  ///
  /// In pt, this message translates to:
  /// **'Atrasadas'**
  String get todayOverdue;

  /// No description provided for @todayUndated.
  ///
  /// In pt, this message translates to:
  /// **'Sem data'**
  String get todayUndated;

  /// No description provided for @tasksLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar as tarefas.'**
  String get tasksLoadError;

  /// No description provided for @tasksNew.
  ///
  /// In pt, this message translates to:
  /// **'Nova tarefa'**
  String get tasksNew;

  /// No description provided for @tasksCreate.
  ///
  /// In pt, this message translates to:
  /// **'Criar tarefa'**
  String get tasksCreate;

  /// No description provided for @tasksSearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Buscar pelo título'**
  String get tasksSearchHint;

  /// No description provided for @tasksCloseSearch.
  ///
  /// In pt, this message translates to:
  /// **'Fechar busca'**
  String get tasksCloseSearch;

  /// No description provided for @tasksFilterAndSort.
  ///
  /// In pt, this message translates to:
  /// **'Filtrar e ordenar'**
  String get tasksFilterAndSort;

  /// No description provided for @tasksNoMatches.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma tarefa com esses filtros.'**
  String get tasksNoMatches;

  /// No description provided for @tasksClearFilters.
  ///
  /// In pt, this message translates to:
  /// **'Limpar filtros'**
  String get tasksClearFilters;

  /// No description provided for @taskKindSimple.
  ///
  /// In pt, this message translates to:
  /// **'Simples'**
  String get taskKindSimple;

  /// No description provided for @taskKindStudy.
  ///
  /// In pt, this message translates to:
  /// **'Estudo'**
  String get taskKindStudy;

  /// No description provided for @taskKindRoutine.
  ///
  /// In pt, this message translates to:
  /// **'Rotina'**
  String get taskKindRoutine;

  /// No description provided for @taskKindEvent.
  ///
  /// In pt, this message translates to:
  /// **'Evento'**
  String get taskKindEvent;

  /// No description provided for @taskStatusTodo.
  ///
  /// In pt, this message translates to:
  /// **'A fazer'**
  String get taskStatusTodo;

  /// No description provided for @taskStatusDoing.
  ///
  /// In pt, this message translates to:
  /// **'Fazendo'**
  String get taskStatusDoing;

  /// No description provided for @taskStatusDone.
  ///
  /// In pt, this message translates to:
  /// **'Feita'**
  String get taskStatusDone;

  /// No description provided for @priorityNone.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma'**
  String get priorityNone;

  /// No description provided for @priorityLow.
  ///
  /// In pt, this message translates to:
  /// **'Baixa'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In pt, this message translates to:
  /// **'Média'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In pt, this message translates to:
  /// **'Alta'**
  String get priorityHigh;

  /// No description provided for @reminderModeNotification.
  ///
  /// In pt, this message translates to:
  /// **'Notificação'**
  String get reminderModeNotification;

  /// No description provided for @reminderModeAlarm.
  ///
  /// In pt, this message translates to:
  /// **'Alarme'**
  String get reminderModeAlarm;

  /// No description provided for @reminderModeNotificationHint.
  ///
  /// In pt, this message translates to:
  /// **'Um aviso discreto, com o som normal.'**
  String get reminderModeNotificationHint;

  /// No description provided for @reminderModeAlarmHint.
  ///
  /// In pt, this message translates to:
  /// **'No celular, toca como despertador: volume alto, sem parar, até você responder. Tem soneca.'**
  String get reminderModeAlarmHint;

  /// No description provided for @reminderFullScreenBanner.
  ///
  /// In pt, this message translates to:
  /// **'Para abrir na tela bloqueada, permita notificações em tela cheia nas configurações do Android.'**
  String get reminderFullScreenBanner;

  /// No description provided for @reminderAllowFullScreen.
  ///
  /// In pt, this message translates to:
  /// **'Permitir tela cheia'**
  String get reminderAllowFullScreen;

  /// No description provided for @fieldTitle.
  ///
  /// In pt, this message translates to:
  /// **'Título'**
  String get fieldTitle;

  /// No description provided for @fieldNotes.
  ///
  /// In pt, this message translates to:
  /// **'Notas'**
  String get fieldNotes;

  /// No description provided for @fieldPriority.
  ///
  /// In pt, this message translates to:
  /// **'Prioridade'**
  String get fieldPriority;

  /// No description provided for @fieldAllDay.
  ///
  /// In pt, this message translates to:
  /// **'Dia inteiro'**
  String get fieldAllDay;

  /// No description provided for @fieldStart.
  ///
  /// In pt, this message translates to:
  /// **'Início'**
  String get fieldStart;

  /// No description provided for @fieldDue.
  ///
  /// In pt, this message translates to:
  /// **'Prazo'**
  String get fieldDue;

  /// No description provided for @fieldNoDate.
  ///
  /// In pt, this message translates to:
  /// **'Sem data'**
  String get fieldNoDate;

  /// No description provided for @fieldRepeat.
  ///
  /// In pt, this message translates to:
  /// **'Repetir'**
  String get fieldRepeat;

  /// No description provided for @repeatNo.
  ///
  /// In pt, this message translates to:
  /// **'Não repete'**
  String get repeatNo;

  /// No description provided for @repeatDaily.
  ///
  /// In pt, this message translates to:
  /// **'Todo dia'**
  String get repeatDaily;

  /// No description provided for @repeatWeekly.
  ///
  /// In pt, this message translates to:
  /// **'Semanal'**
  String get repeatWeekly;

  /// No description provided for @repeatEvery.
  ///
  /// In pt, this message translates to:
  /// **'A cada'**
  String get repeatEvery;

  /// No description provided for @fieldAlarm.
  ///
  /// In pt, this message translates to:
  /// **'Alarme'**
  String get fieldAlarm;

  /// No description provided for @fieldReminder.
  ///
  /// In pt, this message translates to:
  /// **'Lembrete'**
  String get fieldReminder;

  /// No description provided for @reminderNone.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum'**
  String get reminderNone;

  /// No description provided for @reminderAtTime.
  ///
  /// In pt, this message translates to:
  /// **'Na hora'**
  String get reminderAtTime;

  /// No description provided for @reminder5Min.
  ///
  /// In pt, this message translates to:
  /// **'5 min antes'**
  String get reminder5Min;

  /// No description provided for @reminder10Min.
  ///
  /// In pt, this message translates to:
  /// **'10 min antes'**
  String get reminder10Min;

  /// No description provided for @reminder15Min.
  ///
  /// In pt, this message translates to:
  /// **'15 min antes'**
  String get reminder15Min;

  /// No description provided for @reminder30Min.
  ///
  /// In pt, this message translates to:
  /// **'30 min antes'**
  String get reminder30Min;

  /// No description provided for @reminder1Hour.
  ///
  /// In pt, this message translates to:
  /// **'1 hora antes'**
  String get reminder1Hour;

  /// No description provided for @reminder1Day.
  ///
  /// In pt, this message translates to:
  /// **'1 dia antes'**
  String get reminder1Day;

  /// No description provided for @fieldTags.
  ///
  /// In pt, this message translates to:
  /// **'Tags'**
  String get fieldTags;

  /// No description provided for @tagNew.
  ///
  /// In pt, this message translates to:
  /// **'Nova tag'**
  String get tagNew;

  /// No description provided for @fieldIconAndColor.
  ///
  /// In pt, this message translates to:
  /// **'Ícone e cor'**
  String get fieldIconAndColor;

  /// No description provided for @quickDateToday.
  ///
  /// In pt, this message translates to:
  /// **'Hoje'**
  String get quickDateToday;

  /// No description provided for @quickDateTomorrow.
  ///
  /// In pt, this message translates to:
  /// **'Amanhã'**
  String get quickDateTomorrow;

  /// No description provided for @quickDateNextWeek.
  ///
  /// In pt, this message translates to:
  /// **'Daqui a uma semana'**
  String get quickDateNextWeek;

  /// No description provided for @pomodoroFocus.
  ///
  /// In pt, this message translates to:
  /// **'Foco'**
  String get pomodoroFocus;

  /// No description provided for @pomodoroShortBreak.
  ///
  /// In pt, this message translates to:
  /// **'Pausa curta'**
  String get pomodoroShortBreak;

  /// No description provided for @pomodoroLongBreak.
  ///
  /// In pt, this message translates to:
  /// **'Pausa longa'**
  String get pomodoroLongBreak;

  /// No description provided for @pomodoroStart.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar'**
  String get pomodoroStart;

  /// No description provided for @pomodoroPause.
  ///
  /// In pt, this message translates to:
  /// **'Pausar'**
  String get pomodoroPause;

  /// No description provided for @pomodoroResume.
  ///
  /// In pt, this message translates to:
  /// **'Retomar'**
  String get pomodoroResume;

  /// No description provided for @pomodoroStop.
  ///
  /// In pt, this message translates to:
  /// **'Parar'**
  String get pomodoroStop;

  /// No description provided for @pomodoroNoTask.
  ///
  /// In pt, this message translates to:
  /// **'Sem tarefa'**
  String get pomodoroNoTask;

  /// No description provided for @pomodoroPickTask.
  ///
  /// In pt, this message translates to:
  /// **'Tarefa do foco'**
  String get pomodoroPickTask;

  /// No description provided for @pomodoroPausedSuffix.
  ///
  /// In pt, this message translates to:
  /// **'pausado'**
  String get pomodoroPausedSuffix;

  /// No description provided for @pomodoroFocusDone.
  ///
  /// In pt, this message translates to:
  /// **'Foco concluído!'**
  String get pomodoroFocusDone;

  /// No description provided for @pomodoroFocusDoneShort.
  ///
  /// In pt, this message translates to:
  /// **'Foco concluído'**
  String get pomodoroFocusDoneShort;

  /// No description provided for @pomodoroBreakDone.
  ///
  /// In pt, this message translates to:
  /// **'{kind} concluída'**
  String pomodoroBreakDone(String kind);

  /// No description provided for @pomodoroNextRunning.
  ///
  /// In pt, this message translates to:
  /// **'{kind} em andamento'**
  String pomodoroNextRunning(String kind);

  /// No description provided for @pomodoroNextLabel.
  ///
  /// In pt, this message translates to:
  /// **'Próximo: {kind}'**
  String pomodoroNextLabel(String kind);

  /// No description provided for @pomodoroStartNext.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar {kind}'**
  String pomodoroStartNext(String kind);

  /// No description provided for @pomodoroCompleteTask.
  ///
  /// In pt, this message translates to:
  /// **'Concluir \"{title}\"'**
  String pomodoroCompleteTask(String title);

  /// No description provided for @pomodoroCycleProgress.
  ///
  /// In pt, this message translates to:
  /// **'Progresso do ciclo'**
  String get pomodoroCycleProgress;

  /// No description provided for @agendaGoToday.
  ///
  /// In pt, this message translates to:
  /// **'Ir para hoje'**
  String get agendaGoToday;

  /// No description provided for @agendaGoToDate.
  ///
  /// In pt, this message translates to:
  /// **'Ir para a data'**
  String get agendaGoToDate;

  /// No description provided for @agendaDay.
  ///
  /// In pt, this message translates to:
  /// **'Dia'**
  String get agendaDay;

  /// No description provided for @agendaWeek.
  ///
  /// In pt, this message translates to:
  /// **'Semana'**
  String get agendaWeek;

  /// No description provided for @agendaMonth.
  ///
  /// In pt, this message translates to:
  /// **'Mês'**
  String get agendaMonth;

  /// No description provided for @agendaCompletedPomodoros.
  ///
  /// In pt, this message translates to:
  /// **'Pomodoros realizados'**
  String get agendaCompletedPomodoros;

  /// No description provided for @reviewNameLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nome'**
  String get reviewNameLabel;

  /// No description provided for @statsStartFocus.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar foco'**
  String get statsStartFocus;

  /// No description provided for @statsNoFocusGroup.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum foco no período.'**
  String get statsNoFocusGroup;

  /// No description provided for @accountTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Conta e sincronização'**
  String get accountTooltip;

  /// No description provided for @accountSyncing.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizando'**
  String get accountSyncing;

  /// No description provided for @accountOffline.
  ///
  /// In pt, this message translates to:
  /// **'Sem conexão: sincroniza depois'**
  String get accountOffline;

  /// No description provided for @accountPending.
  ///
  /// In pt, this message translates to:
  /// **'Alterações a sincronizar'**
  String get accountPending;

  /// No description provided for @accountError.
  ///
  /// In pt, this message translates to:
  /// **'Erro na sincronização'**
  String get accountError;

  /// No description provided for @accountSynced.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizado'**
  String get accountSynced;

  /// No description provided for @actionClear.
  ///
  /// In pt, this message translates to:
  /// **'Limpar'**
  String get actionClear;

  /// No description provided for @actionBack.
  ///
  /// In pt, this message translates to:
  /// **'Voltar'**
  String get actionBack;

  /// No description provided for @actionAdd.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar'**
  String get actionAdd;

  /// No description provided for @actionRename.
  ///
  /// In pt, this message translates to:
  /// **'Renomear'**
  String get actionRename;

  /// No description provided for @actionDrag.
  ///
  /// In pt, this message translates to:
  /// **'Arrastar'**
  String get actionDrag;

  /// No description provided for @tasksEmptyCreated.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma tarefa criada.'**
  String get tasksEmptyCreated;

  /// No description provided for @tasksExpandSubtasks.
  ///
  /// In pt, this message translates to:
  /// **'Mostrar subtarefas'**
  String get tasksExpandSubtasks;

  /// No description provided for @tasksCollapseSubtasks.
  ///
  /// In pt, this message translates to:
  /// **'Recolher subtarefas'**
  String get tasksCollapseSubtasks;

  /// No description provided for @tasksSortBy.
  ///
  /// In pt, this message translates to:
  /// **'Ordenar por'**
  String get tasksSortBy;

  /// No description provided for @tasksSortManual.
  ///
  /// In pt, this message translates to:
  /// **'Manual'**
  String get tasksSortManual;

  /// No description provided for @tasksSortDue.
  ///
  /// In pt, this message translates to:
  /// **'Prazo'**
  String get tasksSortDue;

  /// No description provided for @tasksSortPriority.
  ///
  /// In pt, this message translates to:
  /// **'Prioridade'**
  String get tasksSortPriority;

  /// No description provided for @tasksSortNewest.
  ///
  /// In pt, this message translates to:
  /// **'Mais recentes'**
  String get tasksSortNewest;

  /// No description provided for @tasksSortTitle.
  ///
  /// In pt, this message translates to:
  /// **'Título'**
  String get tasksSortTitle;

  /// No description provided for @taskLoadOneError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar a tarefa.'**
  String get taskLoadOneError;

  /// No description provided for @taskNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Tarefa não encontrada.'**
  String get taskNotFound;

  /// No description provided for @taskSingular.
  ///
  /// In pt, this message translates to:
  /// **'Tarefa'**
  String get taskSingular;

  /// No description provided for @subtaskSingular.
  ///
  /// In pt, this message translates to:
  /// **'Subtarefa'**
  String get subtaskSingular;

  /// No description provided for @subtaskOf.
  ///
  /// In pt, this message translates to:
  /// **'Subtarefa de {title}'**
  String subtaskOf(String title);

  /// No description provided for @taskChangeStatus.
  ///
  /// In pt, this message translates to:
  /// **'Mudar status'**
  String get taskChangeStatus;

  /// No description provided for @fieldRecurrence.
  ///
  /// In pt, this message translates to:
  /// **'Repetição'**
  String get fieldRecurrence;

  /// No description provided for @subtasksSection.
  ///
  /// In pt, this message translates to:
  /// **'Subtarefas'**
  String get subtasksSection;

  /// No description provided for @subtasksAddHint.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar subtarefa'**
  String get subtasksAddHint;

  /// No description provided for @routineHistory.
  ///
  /// In pt, this message translates to:
  /// **'Histórico'**
  String get routineHistory;

  /// No description provided for @routineNotCompletedYet.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não concluída'**
  String get routineNotCompletedYet;

  /// No description provided for @routineStreakDays.
  ///
  /// In pt, this message translates to:
  /// **'{count} {unit}'**
  String routineStreakDays(int count, String unit);

  /// No description provided for @routineDaySingular.
  ///
  /// In pt, this message translates to:
  /// **'dia seguido'**
  String get routineDaySingular;

  /// No description provided for @routineDayPlural.
  ///
  /// In pt, this message translates to:
  /// **'dias seguidos'**
  String get routineDayPlural;

  /// No description provided for @routineTimeSingular.
  ///
  /// In pt, this message translates to:
  /// **'vez seguida'**
  String get routineTimeSingular;

  /// No description provided for @routineTimePlural.
  ///
  /// In pt, this message translates to:
  /// **'vezes seguidas'**
  String get routineTimePlural;

  /// No description provided for @routineEnded.
  ///
  /// In pt, this message translates to:
  /// **'Rotina encerrada: era a última ocorrência.'**
  String get routineEnded;

  /// No description provided for @routineNext.
  ///
  /// In pt, this message translates to:
  /// **'Rotina concluída. Próxima: {when}.'**
  String routineNext(String when);

  /// No description provided for @taskDeleted.
  ///
  /// In pt, this message translates to:
  /// **'\"{title}\" excluída'**
  String taskDeleted(String title);

  /// No description provided for @taskDeletedWithSubtasks.
  ///
  /// In pt, this message translates to:
  /// **'\"{title}\" e {count} subtarefa(s) excluídas'**
  String taskDeletedWithSubtasks(String title, int count);

  /// No description provided for @reminderMinutesBefore.
  ///
  /// In pt, this message translates to:
  /// **'{minutes} min antes'**
  String reminderMinutesBefore(int minutes);

  /// No description provided for @hubFocusSessions.
  ///
  /// In pt, this message translates to:
  /// **'{count} {unit} de foco (inclui subtarefas)'**
  String hubFocusSessions(int count, String unit);

  /// No description provided for @unitSession.
  ///
  /// In pt, this message translates to:
  /// **'sessão'**
  String get unitSession;

  /// No description provided for @unitSessions.
  ///
  /// In pt, this message translates to:
  /// **'sessões'**
  String get unitSessions;

  /// No description provided for @agendaNextTaskIn.
  ///
  /// In pt, this message translates to:
  /// **'Próxima tarefa em {wait}'**
  String agendaNextTaskIn(String wait);

  /// No description provided for @agendaSearchTask.
  ///
  /// In pt, this message translates to:
  /// **'Buscar tarefa'**
  String get agendaSearchTask;

  /// No description provided for @agendaNoDatedTasks.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma tarefa com data encontrada.'**
  String get agendaNoDatedTasks;

  /// No description provided for @agendaAllDayShort.
  ///
  /// In pt, this message translates to:
  /// **'sem\nhora'**
  String get agendaAllDayShort;

  /// No description provided for @agendaRoutineRescheduled.
  ///
  /// In pt, this message translates to:
  /// **'Rotina reagendada (todas as ocorrências).'**
  String get agendaRoutineRescheduled;

  /// No description provided for @statsDeletedTask.
  ///
  /// In pt, this message translates to:
  /// **'Tarefa excluída'**
  String get statsDeletedTask;

  /// No description provided for @statsNoTag.
  ///
  /// In pt, this message translates to:
  /// **'Sem tag'**
  String get statsNoTag;

  /// No description provided for @statsDeletedTag.
  ///
  /// In pt, this message translates to:
  /// **'Tag excluída'**
  String get statsDeletedTag;

  /// No description provided for @settingsAlarmDiagnostics.
  ///
  /// In pt, this message translates to:
  /// **'Diagnóstico de alarmes'**
  String get settingsAlarmDiagnostics;

  /// No description provided for @settingsAlarmDiagnosticsOk.
  ///
  /// In pt, this message translates to:
  /// **'Tudo certo para tocar'**
  String get settingsAlarmDiagnosticsOk;

  /// No description provided for @settingsAlarmDiagnosticsIssues.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 ajuste recomendado} other{{count} ajustes recomendados}}'**
  String settingsAlarmDiagnosticsIssues(int count);

  /// No description provided for @diagnosticsRefresh.
  ///
  /// In pt, this message translates to:
  /// **'Verificar novamente'**
  String get diagnosticsRefresh;

  /// No description provided for @diagnosticsOpenSettings.
  ///
  /// In pt, this message translates to:
  /// **'Abrir'**
  String get diagnosticsOpenSettings;

  /// No description provided for @diagnosticsSummaryOk.
  ///
  /// In pt, this message translates to:
  /// **'O aparelho está configurado para entregar seus lembretes e alarmes no horário.'**
  String get diagnosticsSummaryOk;

  /// No description provided for @diagnosticsSummaryIssues.
  ///
  /// In pt, this message translates to:
  /// **'Alguns ajustes do Android podem impedir ou atrasar seus lembretes.'**
  String get diagnosticsSummaryIssues;

  /// No description provided for @diagNotificationsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Notificações do app'**
  String get diagNotificationsTitle;

  /// No description provided for @diagNotificationsOk.
  ///
  /// In pt, this message translates to:
  /// **'Permitidas pelo Android.'**
  String get diagNotificationsOk;

  /// No description provided for @diagNotificationsOff.
  ///
  /// In pt, this message translates to:
  /// **'Estão desligadas — nenhum lembrete ou alarme vai aparecer.'**
  String get diagNotificationsOff;

  /// No description provided for @diagRemindersChannelTitle.
  ///
  /// In pt, this message translates to:
  /// **'Canal de lembretes'**
  String get diagRemindersChannelTitle;

  /// No description provided for @diagRemindersChannelOk.
  ///
  /// In pt, this message translates to:
  /// **'Som e avisos habilitados.'**
  String get diagRemindersChannelOk;

  /// No description provided for @diagRemindersChannelMuted.
  ///
  /// In pt, this message translates to:
  /// **'O canal está silenciado — notificações comuns não vão tocar.'**
  String get diagRemindersChannelMuted;

  /// No description provided for @diagAlarmsChannelTitle.
  ///
  /// In pt, this message translates to:
  /// **'Canal de alarmes'**
  String get diagAlarmsChannelTitle;

  /// No description provided for @diagAlarmsChannelOk.
  ///
  /// In pt, this message translates to:
  /// **'Canal de despertador habilitado.'**
  String get diagAlarmsChannelOk;

  /// No description provided for @diagAlarmsChannelMuted.
  ///
  /// In pt, this message translates to:
  /// **'O canal está silenciado — tarefas em modo Alarme não vão tocar.'**
  String get diagAlarmsChannelMuted;

  /// No description provided for @diagExactAlarmsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Alarmes exatos'**
  String get diagExactAlarmsTitle;

  /// No description provided for @diagExactAlarmsOk.
  ///
  /// In pt, this message translates to:
  /// **'O app pode agendar no minuto exato.'**
  String get diagExactAlarmsOk;

  /// No description provided for @diagExactAlarmsDenied.
  ///
  /// In pt, this message translates to:
  /// **'Negado — lembretes podem atrasar ou falhar.'**
  String get diagExactAlarmsDenied;

  /// No description provided for @diagFullScreenTitle.
  ///
  /// In pt, this message translates to:
  /// **'Alarmes em tela cheia'**
  String get diagFullScreenTitle;

  /// No description provided for @diagFullScreenOk.
  ///
  /// In pt, this message translates to:
  /// **'Pode abrir sobre a tela bloqueada.'**
  String get diagFullScreenOk;

  /// No description provided for @diagFullScreenDenied.
  ///
  /// In pt, this message translates to:
  /// **'Sem permissão — o alarme pode não aparecer na tela bloqueada.'**
  String get diagFullScreenDenied;

  /// No description provided for @diagBatteryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Otimização de bateria'**
  String get diagBatteryTitle;

  /// No description provided for @diagBatteryOk.
  ///
  /// In pt, this message translates to:
  /// **'Sem restrições em segundo plano.'**
  String get diagBatteryOk;

  /// No description provided for @diagBatteryRestricted.
  ///
  /// In pt, this message translates to:
  /// **'Com restrição — aparelhos (ex.: \"apps em suspensão\" da Samsung) podem atrasar alarmes.'**
  String get diagBatteryRestricted;

  /// No description provided for @formDiagnosticsWarning.
  ///
  /// In pt, this message translates to:
  /// **'Este lembrete pode não tocar: confira as permissões de notificação e alarme.'**
  String get formDiagnosticsWarning;

  /// No description provided for @formDiagnosticsAction.
  ///
  /// In pt, this message translates to:
  /// **'Ver diagnóstico'**
  String get formDiagnosticsAction;

  /// No description provided for @actionSnooze.
  ///
  /// In pt, this message translates to:
  /// **'Adiar'**
  String get actionSnooze;

  /// No description provided for @snooze10Min.
  ///
  /// In pt, this message translates to:
  /// **'10 min'**
  String get snooze10Min;

  /// No description provided for @snooze1Hour.
  ///
  /// In pt, this message translates to:
  /// **'1 h'**
  String get snooze1Hour;

  /// No description provided for @snoozeTomorrowMorning.
  ///
  /// In pt, this message translates to:
  /// **'Amanhã cedo ({time})'**
  String snoozeTomorrowMorning(String time);

  /// No description provided for @snoozedUntil.
  ///
  /// In pt, this message translates to:
  /// **'Lembrete adiado para {when}.'**
  String snoozedUntil(String when);

  /// No description provided for @settingsDailySummary.
  ///
  /// In pt, this message translates to:
  /// **'Avisar todo dia'**
  String get settingsDailySummary;

  /// No description provided for @settingsDailySummaryHint.
  ///
  /// In pt, this message translates to:
  /// **'Avisa sobre tarefas de hoje e atrasadas às {hour}h'**
  String settingsDailySummaryHint(int hour);

  /// No description provided for @settingsDailySummaryOffHint.
  ///
  /// In pt, this message translates to:
  /// **'Receba um resumo diário de tarefas pendentes'**
  String get settingsDailySummaryOffHint;

  /// No description provided for @settingsHourLabel.
  ///
  /// In pt, this message translates to:
  /// **'Horário'**
  String get settingsHourLabel;

  /// No description provided for @fieldReminders.
  ///
  /// In pt, this message translates to:
  /// **'Lembretes'**
  String get fieldReminders;

  /// No description provided for @fieldNagIfOverdue.
  ///
  /// In pt, this message translates to:
  /// **'Insistir se atrasar'**
  String get fieldNagIfOverdue;

  /// No description provided for @nagHubDetail.
  ///
  /// In pt, this message translates to:
  /// **'A cada {minutes} min (até {max}×)'**
  String nagHubDetail(int minutes, int max);

  /// No description provided for @actionImport.
  ///
  /// In pt, this message translates to:
  /// **'Importar'**
  String get actionImport;

  /// No description provided for @cardFront.
  ///
  /// In pt, this message translates to:
  /// **'Frente'**
  String get cardFront;

  /// No description provided for @cardBack.
  ///
  /// In pt, this message translates to:
  /// **'Verso'**
  String get cardBack;

  /// No description provided for @syncCloudHasData.
  ///
  /// In pt, this message translates to:
  /// **'Já existem dados na nuvem'**
  String get syncCloudHasData;

  /// No description provided for @syncCloudHasDataOtherAccount.
  ///
  /// In pt, this message translates to:
  /// **'A nova conta tem um Google Drive diferente, com dados do My Cadence. O que fazer com os dados deste aparelho?'**
  String get syncCloudHasDataOtherAccount;

  /// No description provided for @syncCloudHasDataThisAccount.
  ///
  /// In pt, this message translates to:
  /// **'Esta conta já tem dados do My Cadence. O que fazer com os dados deste aparelho?'**
  String get syncCloudHasDataThisAccount;

  /// No description provided for @syncUseCloudOnly.
  ///
  /// In pt, this message translates to:
  /// **'Usar só os da nuvem'**
  String get syncUseCloudOnly;

  /// No description provided for @syncMerge.
  ///
  /// In pt, this message translates to:
  /// **'Juntar'**
  String get syncMerge;

  /// No description provided for @syncCloudLoaded.
  ///
  /// In pt, this message translates to:
  /// **'Dados da nuvem carregados. Uma cópia dos anteriores foi guardada.'**
  String get syncCloudLoaded;

  /// No description provided for @backupRestoreCopy.
  ///
  /// In pt, this message translates to:
  /// **'Restaurar cópia'**
  String get backupRestoreCopy;

  /// No description provided for @backupDailyCopyHint.
  ///
  /// In pt, this message translates to:
  /// **'O app guarda uma cópia por dia'**
  String get backupDailyCopyHint;

  /// No description provided for @syncWithDrive.
  ///
  /// In pt, this message translates to:
  /// **'Sincronize com o Google Drive'**
  String get syncWithDrive;

  /// No description provided for @syncDriveExplain.
  ///
  /// In pt, this message translates to:
  /// **'Seus dados ficam numa pasta privada do app no seu Google Drive, usando o seu espaço. Só este app enxerga essa pasta.'**
  String get syncDriveExplain;

  /// No description provided for @syncConnectGoogle.
  ///
  /// In pt, this message translates to:
  /// **'Conectar com Google'**
  String get syncConnectGoogle;

  /// No description provided for @syncNotConfigured.
  ///
  /// In pt, this message translates to:
  /// **'Login com Google ainda não configurado neste app.'**
  String get syncNotConfigured;

  /// No description provided for @syncStatusSyncing.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizando…'**
  String get syncStatusSyncing;

  /// No description provided for @syncStatusOffline.
  ///
  /// In pt, this message translates to:
  /// **'Sem conexão. Sincroniza quando voltar.'**
  String get syncStatusOffline;

  /// No description provided for @syncStatusPending.
  ///
  /// In pt, this message translates to:
  /// **'Alterações a sincronizar'**
  String get syncStatusPending;

  /// No description provided for @syncStatusError.
  ///
  /// In pt, this message translates to:
  /// **'Erro ao sincronizar'**
  String get syncStatusError;

  /// No description provided for @syncStatusSyncedAgo.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizado {ago}'**
  String syncStatusSyncedAgo(String ago);

  /// No description provided for @syncStatusNever.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não sincronizado'**
  String get syncStatusNever;

  /// No description provided for @syncAgoNow.
  ///
  /// In pt, this message translates to:
  /// **'agora há pouco'**
  String get syncAgoNow;

  /// No description provided for @syncAgoMinutes.
  ///
  /// In pt, this message translates to:
  /// **'há {count} min'**
  String syncAgoMinutes(int count);

  /// No description provided for @syncAgoHours.
  ///
  /// In pt, this message translates to:
  /// **'há {count} h'**
  String syncAgoHours(int count);

  /// No description provided for @syncAgoDays.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{há 1 dia} other{há {count} dias}}'**
  String syncAgoDays(int count);

  /// No description provided for @syncSignInAgain.
  ///
  /// In pt, this message translates to:
  /// **'Entrar novamente'**
  String get syncSignInAgain;

  /// No description provided for @syncUseCloudData.
  ///
  /// In pt, this message translates to:
  /// **'Usar os dados da nuvem'**
  String get syncUseCloudData;

  /// No description provided for @syncNow.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizar agora'**
  String get syncNow;

  /// No description provided for @syncAuto.
  ///
  /// In pt, this message translates to:
  /// **'Sincronização automática'**
  String get syncAuto;

  /// No description provided for @syncAutoHint.
  ///
  /// In pt, this message translates to:
  /// **'Ao abrir, ao voltar ao app e após alterações'**
  String get syncAutoHint;

  /// No description provided for @syncSwitchAccount.
  ///
  /// In pt, this message translates to:
  /// **'Trocar conta'**
  String get syncSwitchAccount;

  /// No description provided for @syncDisconnect.
  ///
  /// In pt, this message translates to:
  /// **'Desconectar'**
  String get syncDisconnect;

  /// No description provided for @syncDisconnected.
  ///
  /// In pt, this message translates to:
  /// **'Desconectado. Os dados continuam neste aparelho.'**
  String get syncDisconnected;

  /// No description provided for @syncDeviceName.
  ///
  /// In pt, this message translates to:
  /// **'Nome deste aparelho'**
  String get syncDeviceName;

  /// No description provided for @syncLog.
  ///
  /// In pt, this message translates to:
  /// **'Log de sync'**
  String get syncLog;

  /// No description provided for @syncLogEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma sincronização ainda.'**
  String get syncLogEmpty;

  /// No description provided for @backupExported.
  ///
  /// In pt, this message translates to:
  /// **'Backup exportado.'**
  String get backupExported;

  /// No description provided for @backupNoCopies.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma cópia guardada ainda.'**
  String get backupNoCopies;

  /// No description provided for @backupReplaceAllQuestion.
  ///
  /// In pt, this message translates to:
  /// **'Substituir tudo?'**
  String get backupReplaceAllQuestion;

  /// No description provided for @backupReplaceWarning.
  ///
  /// In pt, this message translates to:
  /// **'Os dados deste aparelho serão trocados pelos do arquivo. Antes, uma cópia dos dados atuais fica guardada no app.'**
  String get backupReplaceWarning;

  /// No description provided for @backupReplace.
  ///
  /// In pt, this message translates to:
  /// **'Substituir'**
  String get backupReplace;

  /// No description provided for @backupReplaced.
  ///
  /// In pt, this message translates to:
  /// **'Dados substituídos. Uma cópia dos anteriores foi guardada.'**
  String get backupReplaced;

  /// No description provided for @backupNothingNew.
  ///
  /// In pt, this message translates to:
  /// **'Nada novo no arquivo.'**
  String get backupNothingNew;

  /// No description provided for @backupMerged.
  ///
  /// In pt, this message translates to:
  /// **'Backup mesclado: {inserted} novos, {updated} atualizados, {deleted} excluídos.'**
  String backupMerged(int inserted, int updated, int deleted);

  /// No description provided for @backupImportTitle.
  ///
  /// In pt, this message translates to:
  /// **'Importar backup'**
  String get backupImportTitle;

  /// No description provided for @backupFrom.
  ///
  /// In pt, this message translates to:
  /// **'De {when}'**
  String backupFrom(String when);

  /// No description provided for @countTasks.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 tarefa} other{{count} tarefas}}'**
  String countTasks(int count);

  /// No description provided for @backupMerge.
  ///
  /// In pt, this message translates to:
  /// **'Mesclar'**
  String get backupMerge;

  /// No description provided for @backupMergeHint.
  ///
  /// In pt, this message translates to:
  /// **'Junta com os dados deste aparelho. Nada é apagado.'**
  String get backupMergeHint;

  /// No description provided for @backupReplaceAll.
  ///
  /// In pt, this message translates to:
  /// **'Substituir tudo'**
  String get backupReplaceAll;

  /// No description provided for @backupReplaceAllHint.
  ///
  /// In pt, this message translates to:
  /// **'Troca os dados deste aparelho pelos do arquivo.'**
  String get backupReplaceAllHint;

  /// No description provided for @pickerIcon.
  ///
  /// In pt, this message translates to:
  /// **'Ícone'**
  String get pickerIcon;

  /// No description provided for @pickerColor.
  ///
  /// In pt, this message translates to:
  /// **'Cor'**
  String get pickerColor;

  /// No description provided for @pickerUseDefault.
  ///
  /// In pt, this message translates to:
  /// **'Usar padrão'**
  String get pickerUseDefault;

  /// No description provided for @pickerColorSection.
  ///
  /// In pt, this message translates to:
  /// **'Cor'**
  String get pickerColorSection;

  /// No description provided for @pickerSearchIcon.
  ///
  /// In pt, this message translates to:
  /// **'Buscar ícone'**
  String get pickerSearchIcon;

  /// No description provided for @actionApply.
  ///
  /// In pt, this message translates to:
  /// **'Aplicar'**
  String get actionApply;

  /// No description provided for @timelineFocus.
  ///
  /// In pt, this message translates to:
  /// **'Foco {range}'**
  String timelineFocus(String range);

  /// No description provided for @fieldWhen.
  ///
  /// In pt, this message translates to:
  /// **'Quando'**
  String get fieldWhen;

  /// No description provided for @repeatStarts.
  ///
  /// In pt, this message translates to:
  /// **'Começa'**
  String get repeatStarts;

  /// No description provided for @repeatEnds.
  ///
  /// In pt, this message translates to:
  /// **'Termina'**
  String get repeatEnds;

  /// No description provided for @remindersNeedDate.
  ///
  /// In pt, this message translates to:
  /// **'Escolha um dia em Quando para poder receber avisos.'**
  String get remindersNeedDate;

  /// No description provided for @reminderOnTheDay.
  ///
  /// In pt, this message translates to:
  /// **'No dia, às {hour}h'**
  String reminderOnTheDay(int hour);

  /// No description provided for @reminderDaysBefore.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 dia antes} other{{count} dias antes}}'**
  String reminderDaysBefore(int count);

  /// No description provided for @reminderWeeksBefore.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 semana antes} other{{count} semanas antes}}'**
  String reminderWeeksBefore(int count);

  /// No description provided for @remindersPreview.
  ///
  /// In pt, this message translates to:
  /// **'Avisos: {when}.'**
  String remindersPreview(String when);

  /// No description provided for @remindersPreviewFirst.
  ///
  /// In pt, this message translates to:
  /// **'Na primeira vez: {when}.'**
  String remindersPreviewFirst(String when);

  /// No description provided for @manualTimeLog.
  ///
  /// In pt, this message translates to:
  /// **'Registrar tempo'**
  String get manualTimeLog;

  /// No description provided for @manualTimeTitle.
  ///
  /// In pt, this message translates to:
  /// **'Registrar tempo feito'**
  String get manualTimeTitle;

  /// No description provided for @manualTimeHint.
  ///
  /// In pt, this message translates to:
  /// **'Para quando você trabalhou sem o pomodoro. Conta no tempo de foco e nas métricas, mas não como pomodoro concluído.'**
  String get manualTimeHint;

  /// No description provided for @manualTimeHours.
  ///
  /// In pt, this message translates to:
  /// **'Horas'**
  String get manualTimeHours;

  /// No description provided for @manualTimeMinutes.
  ///
  /// In pt, this message translates to:
  /// **'Minutos'**
  String get manualTimeMinutes;

  /// No description provided for @manualTimeDay.
  ///
  /// In pt, this message translates to:
  /// **'Dia'**
  String get manualTimeDay;

  /// No description provided for @manualTimeStart.
  ///
  /// In pt, this message translates to:
  /// **'Começou às'**
  String get manualTimeStart;

  /// No description provided for @manualTimeSaved.
  ///
  /// In pt, this message translates to:
  /// **'{duration} registrados.'**
  String manualTimeSaved(String duration);

  /// No description provided for @manualTimeEntries.
  ///
  /// In pt, this message translates to:
  /// **'Registros manuais'**
  String get manualTimeEntries;

  /// No description provided for @manualTimeDelete.
  ///
  /// In pt, this message translates to:
  /// **'Excluir registro'**
  String get manualTimeDelete;

  /// No description provided for @taskStatusPaused.
  ///
  /// In pt, this message translates to:
  /// **'Pausada'**
  String get taskStatusPaused;

  /// No description provided for @rescheduleAction.
  ///
  /// In pt, this message translates to:
  /// **'Reagendar'**
  String get rescheduleAction;

  /// No description provided for @rescheduleChoose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher data'**
  String get rescheduleChoose;

  /// No description provided for @rescheduledTo.
  ///
  /// In pt, this message translates to:
  /// **'Reagendada para {date}.'**
  String rescheduledTo(String date);

  /// No description provided for @rescheduleResumesHint.
  ///
  /// In pt, this message translates to:
  /// **'Reagendar também retoma a tarefa pausada.'**
  String get rescheduleResumesHint;

  /// No description provided for @pausedBanner.
  ///
  /// In pt, this message translates to:
  /// **'Pausada: não aparece no Hoje, nos atrasados nem nos lembretes até ser retomada.'**
  String get pausedBanner;

  /// No description provided for @actionResume.
  ///
  /// In pt, this message translates to:
  /// **'Retomar'**
  String get actionResume;

  /// No description provided for @fieldEstimatedTime.
  ///
  /// In pt, this message translates to:
  /// **'Tempo previsto'**
  String get fieldEstimatedTime;

  /// No description provided for @quickAddHint.
  ///
  /// In pt, this message translates to:
  /// **'O que precisa fazer?'**
  String get quickAddHint;

  /// No description provided for @searchAllTooltip.
  ///
  /// In pt, this message translates to:
  /// **'Buscar tarefas'**
  String get searchAllTooltip;

  /// No description provided for @searchHint.
  ///
  /// In pt, this message translates to:
  /// **'Buscar tarefas'**
  String get searchHint;

  /// No description provided for @searchIntro.
  ///
  /// In pt, this message translates to:
  /// **'Digite ao menos 2 letras. A busca olha o título e as notas das tarefas.'**
  String get searchIntro;

  /// No description provided for @searchNoResults.
  ///
  /// In pt, this message translates to:
  /// **'Nada encontrado.'**
  String get searchNoResults;

  /// No description provided for @searchClear.
  ///
  /// In pt, this message translates to:
  /// **'Limpar'**
  String get searchClear;

  /// No description provided for @weekReviewTitle.
  ///
  /// In pt, this message translates to:
  /// **'Revisão da semana'**
  String get weekReviewTitle;

  /// No description provided for @weekPrevious.
  ///
  /// In pt, this message translates to:
  /// **'Semana anterior'**
  String get weekPrevious;

  /// No description provided for @weekNext.
  ///
  /// In pt, this message translates to:
  /// **'Próxima semana'**
  String get weekNext;

  /// No description provided for @weekCompleted.
  ///
  /// In pt, this message translates to:
  /// **'Concluídas'**
  String get weekCompleted;

  /// No description provided for @weekRoutines.
  ///
  /// In pt, this message translates to:
  /// **'Rotinas cumpridas'**
  String get weekRoutines;

  /// No description provided for @weekFocus.
  ///
  /// In pt, this message translates to:
  /// **'Foco'**
  String get weekFocus;

  /// No description provided for @weekByTag.
  ///
  /// In pt, this message translates to:
  /// **'Tempo por tag'**
  String get weekByTag;

  /// No description provided for @weekNoFocus.
  ///
  /// In pt, this message translates to:
  /// **'Sem tempo de foco nesta semana.'**
  String get weekNoFocus;

  /// No description provided for @weekOverdue.
  ///
  /// In pt, this message translates to:
  /// **'Ficou para trás'**
  String get weekOverdue;

  /// No description provided for @weekNoOverdue.
  ///
  /// In pt, this message translates to:
  /// **'Nada atrasado. Boa!'**
  String get weekNoOverdue;

  /// No description provided for @weekAllToToday.
  ///
  /// In pt, this message translates to:
  /// **'Todas para hoje'**
  String get weekAllToToday;

  /// No description provided for @weekMovedToToday.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 tarefa movida para hoje.} other{{count} tarefas movidas para hoje.}}'**
  String weekMovedToToday(int count);

  /// No description provided for @weekNoCompleted.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma tarefa concluída nesta semana.'**
  String get weekNoCompleted;

  /// No description provided for @templateSave.
  ///
  /// In pt, this message translates to:
  /// **'Salvar como modelo'**
  String get templateSave;

  /// No description provided for @templateName.
  ///
  /// In pt, this message translates to:
  /// **'Nome do modelo'**
  String get templateName;

  /// No description provided for @templateSaved.
  ///
  /// In pt, this message translates to:
  /// **'Modelo \"{name}\" salvo.'**
  String templateSaved(String name);

  /// No description provided for @templateUse.
  ///
  /// In pt, this message translates to:
  /// **'Modelo'**
  String get templateUse;

  /// No description provided for @templatePickTitle.
  ///
  /// In pt, this message translates to:
  /// **'Criar a partir de um modelo'**
  String get templatePickTitle;

  /// No description provided for @templatePickHint.
  ///
  /// In pt, this message translates to:
  /// **'A tarefa é criada com tags, aparência, estimativa, lembretes e subtarefas do modelo; depois escolha as datas.'**
  String get templatePickHint;

  /// No description provided for @templateDelete.
  ///
  /// In pt, this message translates to:
  /// **'Excluir modelo'**
  String get templateDelete;

  /// No description provided for @templateSubtasks.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{sem subtarefas} =1{1 subtarefa} other{{count} subtarefas}}'**
  String templateSubtasks(int count);

  /// No description provided for @weekReviewShort.
  ///
  /// In pt, this message translates to:
  /// **'Semana'**
  String get weekReviewShort;

  /// No description provided for @navTags.
  ///
  /// In pt, this message translates to:
  /// **'Tags'**
  String get navTags;

  /// No description provided for @tagEdit.
  ///
  /// In pt, this message translates to:
  /// **'Editar tag'**
  String get tagEdit;

  /// No description provided for @tagOptions.
  ///
  /// In pt, this message translates to:
  /// **'Opções da tag'**
  String get tagOptions;

  /// No description provided for @tagDuplicateError.
  ///
  /// In pt, this message translates to:
  /// **'Já existe uma tag com esse nome.'**
  String get tagDuplicateError;

  /// No description provided for @tagsEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma tag criada ainda.'**
  String get tagsEmpty;

  /// No description provided for @tagsLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar as tags.'**
  String get tagsLoadError;

  /// No description provided for @tagTaskCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhuma tarefa} =1{1 tarefa} other{{count} tarefas}}'**
  String tagTaskCount(int count);

  /// No description provided for @tagDeleteTitle.
  ///
  /// In pt, this message translates to:
  /// **'Excluir \"{name}\"?'**
  String tagDeleteTitle(String name);

  /// No description provided for @tagDeleteUnusedMessage.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma tarefa usa esta tag.'**
  String get tagDeleteUnusedMessage;

  /// No description provided for @tagDeleteUsedMessage.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Esta tag está em 1 tarefa; ela perde a tag.} other{Esta tag está em {count} tarefas; elas perdem a tag.}}'**
  String tagDeleteUsedMessage(int count);

  /// No description provided for @tagDeleted.
  ///
  /// In pt, this message translates to:
  /// **'Tag \"{name}\" excluída.'**
  String tagDeleted(String name);

  /// No description provided for @tagViewTasks.
  ///
  /// In pt, this message translates to:
  /// **'Ver tarefas'**
  String get tagViewTasks;

  /// No description provided for @navTrash.
  ///
  /// In pt, this message translates to:
  /// **'Lixeira'**
  String get navTrash;

  /// No description provided for @trashHint.
  ///
  /// In pt, this message translates to:
  /// **'Itens excluídos ficam disponíveis aqui para restaurar.'**
  String get trashHint;

  /// No description provided for @trashEmpty.
  ///
  /// In pt, this message translates to:
  /// **'A lixeira está vazia.'**
  String get trashEmpty;

  /// No description provided for @trashFilterAll.
  ///
  /// In pt, this message translates to:
  /// **'Tudo'**
  String get trashFilterAll;

  /// No description provided for @trashKindTask.
  ///
  /// In pt, this message translates to:
  /// **'Tarefa'**
  String get trashKindTask;

  /// No description provided for @trashKindTag.
  ///
  /// In pt, this message translates to:
  /// **'Tag'**
  String get trashKindTag;

  /// No description provided for @trashRestore.
  ///
  /// In pt, this message translates to:
  /// **'Restaurar'**
  String get trashRestore;

  /// No description provided for @trashRestored.
  ///
  /// In pt, this message translates to:
  /// **'\"{title}\" restaurado.'**
  String trashRestored(String title);

  /// No description provided for @repeatSkipMissed.
  ///
  /// In pt, this message translates to:
  /// **'Pular os dias perdidos'**
  String get repeatSkipMissed;

  /// No description provided for @repeatSkipMissedHint.
  ///
  /// In pt, this message translates to:
  /// **'Não acumula tarefas atrasadas'**
  String get repeatSkipMissedHint;

  /// No description provided for @routineMissedCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 não concluída} other{{count} não concluídas}}'**
  String routineMissedCount(int count);

  /// No description provided for @routineMarkAsDone.
  ///
  /// In pt, this message translates to:
  /// **'Marcar como concluída'**
  String get routineMarkAsDone;

  /// No description provided for @routineMissedDialogTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ocorrência não concluída'**
  String get routineMissedDialogTitle;

  /// No description provided for @routineMissedDialogBody.
  ///
  /// In pt, this message translates to:
  /// **'\"{title}\" não foi concluída neste dia. Você pode marcá-la como concluída ou abrir a tarefa.'**
  String routineMissedDialogBody(String title);

  /// No description provided for @routineOpenTask.
  ///
  /// In pt, this message translates to:
  /// **'Abrir tarefa'**
  String get routineOpenTask;

  /// No description provided for @routineDoneCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 concluída} other{{count} concluídas}}'**
  String routineDoneCount(int count);

  /// No description provided for @routineHistorySearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Buscar por dia (ex.: 26/11 ou qui)'**
  String get routineHistorySearchHint;

  /// No description provided for @routineHistoryPickDate.
  ///
  /// In pt, this message translates to:
  /// **'Filtrar por data'**
  String get routineHistoryPickDate;

  /// No description provided for @routineHistoryFilterAll.
  ///
  /// In pt, this message translates to:
  /// **'Todos ({count})'**
  String routineHistoryFilterAll(int count);

  /// No description provided for @routineHistoryFilterDone.
  ///
  /// In pt, this message translates to:
  /// **'Concluídas ({count})'**
  String routineHistoryFilterDone(int count);

  /// No description provided for @routineHistoryFilterMissed.
  ///
  /// In pt, this message translates to:
  /// **'Não concluídas ({count})'**
  String routineHistoryFilterMissed(int count);

  /// No description provided for @routineHistoryEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma ocorrência registrada ainda.'**
  String get routineHistoryEmpty;

  /// No description provided for @routineHistoryNoMatches.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum dia encontrado para esse filtro.'**
  String get routineHistoryNoMatches;

  /// No description provided for @routineStatusDone.
  ///
  /// In pt, this message translates to:
  /// **'Concluída'**
  String get routineStatusDone;

  /// No description provided for @routineStatusMissed.
  ///
  /// In pt, this message translates to:
  /// **'Não concluída'**
  String get routineStatusMissed;

  /// No description provided for @routineMarkAsMissed.
  ///
  /// In pt, this message translates to:
  /// **'Marcar como não concluída'**
  String get routineMarkAsMissed;

  /// No description provided for @shareReceiveTitle.
  ///
  /// In pt, this message translates to:
  /// **'Salvar no Cadence'**
  String get shareReceiveTitle;

  /// No description provided for @shareSavedTask.
  ///
  /// In pt, this message translates to:
  /// **'Tarefa salva.'**
  String get shareSavedTask;

  /// No description provided for @settingsDailyFocusGoal.
  ///
  /// In pt, this message translates to:
  /// **'Meta de foco por dia'**
  String get settingsDailyFocusGoal;

  /// No description provided for @settingsDailyGoalOff.
  ///
  /// In pt, this message translates to:
  /// **'Desativada'**
  String get settingsDailyGoalOff;

  /// No description provided for @dailyGoalFocusToday.
  ///
  /// In pt, this message translates to:
  /// **'Foco hoje'**
  String get dailyGoalFocusToday;

  /// No description provided for @countTags.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 tag} other{{count} tags}}'**
  String countTags(int count);

  /// No description provided for @notesHint.
  ///
  /// In pt, this message translates to:
  /// **'Notas ou links'**
  String get notesHint;

  /// No description provided for @fieldRemind.
  ///
  /// In pt, this message translates to:
  /// **'Lembrar'**
  String get fieldRemind;

  /// No description provided for @actionDone.
  ///
  /// In pt, this message translates to:
  /// **'Pronto'**
  String get actionDone;

  /// No description provided for @actionChoose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher'**
  String get actionChoose;

  /// No description provided for @whenNextMonday.
  ///
  /// In pt, this message translates to:
  /// **'Próxima segunda'**
  String get whenNextMonday;

  /// No description provided for @whenOtherDate.
  ///
  /// In pt, this message translates to:
  /// **'Outra data'**
  String get whenOtherDate;

  /// No description provided for @allDayHint.
  ///
  /// In pt, this message translates to:
  /// **'Sem hora marcada'**
  String get allDayHint;

  /// No description provided for @whenNoEnd.
  ///
  /// In pt, this message translates to:
  /// **'Sem fim'**
  String get whenNoEnd;

  /// No description provided for @whenSpanStart.
  ///
  /// In pt, this message translates to:
  /// **'Início em outro dia'**
  String get whenSpanStart;

  /// No description provided for @whenNoDateSentence.
  ///
  /// In pt, this message translates to:
  /// **'Fica sem data, na lista de tarefas.'**
  String get whenNoDateSentence;

  /// No description provided for @whenAllDaySentence.
  ///
  /// In pt, this message translates to:
  /// **'{when}, o dia inteiro.'**
  String whenAllDaySentence(String when);

  /// No description provided for @whenAtSentence.
  ///
  /// In pt, this message translates to:
  /// **'{when} às {time}.'**
  String whenAtSentence(String when, String time);

  /// No description provided for @repeatWorkdays.
  ///
  /// In pt, this message translates to:
  /// **'Dias úteis'**
  String get repeatWorkdays;

  /// No description provided for @repeatEveryDays.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 dia} other{{count} dias}}'**
  String repeatEveryDays(int count);

  /// No description provided for @repeatEveryWeeks.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 semana} other{{count} semanas}}'**
  String repeatEveryWeeks(int count);

  /// No description provided for @repeatHasEnd.
  ///
  /// In pt, this message translates to:
  /// **'Tem data para acabar'**
  String get repeatHasEnd;

  /// No description provided for @repeatEndsOff.
  ///
  /// In pt, this message translates to:
  /// **'Repete até você parar'**
  String get repeatEndsOff;

  /// No description provided for @repeatEndsOn.
  ///
  /// In pt, this message translates to:
  /// **'Termina em {date}'**
  String repeatEndsOn(String date);

  /// No description provided for @repeatOnce.
  ///
  /// In pt, this message translates to:
  /// **'Acontece uma vez só.'**
  String get repeatOnce;

  /// No description provided for @repeatUpcoming.
  ///
  /// In pt, this message translates to:
  /// **'Próximas: {dates}.'**
  String repeatUpcoming(String dates);

  /// No description provided for @repeatUpcomingAt.
  ///
  /// In pt, this message translates to:
  /// **'Próximas: {dates}, às {time}.'**
  String repeatUpcomingAt(String dates, String time);

  /// No description provided for @remindAgainEvery.
  ///
  /// In pt, this message translates to:
  /// **'Se eu não concluir, avisar de novo a cada'**
  String get remindAgainEvery;

  /// No description provided for @remindAgainNo.
  ///
  /// In pt, this message translates to:
  /// **'Não'**
  String get remindAgainNo;

  /// No description provided for @minutesShort.
  ///
  /// In pt, this message translates to:
  /// **'{minutes} min'**
  String minutesShort(int minutes);

  /// No description provided for @reminderSameDay.
  ///
  /// In pt, this message translates to:
  /// **'No dia'**
  String get reminderSameDay;

  /// No description provided for @remindersNone.
  ///
  /// In pt, this message translates to:
  /// **'Sem aviso'**
  String get remindersNone;

  /// No description provided for @remindersNoneSentence.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum aviso para esta tarefa.'**
  String get remindersNoneSentence;

  /// No description provided for @remindersCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 aviso} other{{count} avisos}}'**
  String remindersCount(int count);

  /// No description provided for @tagsNoneSelected.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma'**
  String get tagsNoneSelected;

  /// No description provided for @estimateOther.
  ///
  /// In pt, this message translates to:
  /// **'Outro tempo'**
  String get estimateOther;

  /// No description provided for @statsPeriodWeek.
  ///
  /// In pt, this message translates to:
  /// **'Semana'**
  String get statsPeriodWeek;

  /// No description provided for @statsPeriodMonth.
  ///
  /// In pt, this message translates to:
  /// **'Mês'**
  String get statsPeriodMonth;

  /// No description provided for @statsPeriodHalfYear.
  ///
  /// In pt, this message translates to:
  /// **'6 meses'**
  String get statsPeriodHalfYear;

  /// No description provided for @statsFocusWeek.
  ///
  /// In pt, this message translates to:
  /// **'Foco nesta semana'**
  String get statsFocusWeek;

  /// No description provided for @statsFocusMonth.
  ///
  /// In pt, this message translates to:
  /// **'Foco neste mês'**
  String get statsFocusMonth;

  /// No description provided for @statsFocusHalfYear.
  ///
  /// In pt, this message translates to:
  /// **'Foco nos últimos 6 meses'**
  String get statsFocusHalfYear;

  /// No description provided for @statsPreviousWeek.
  ///
  /// In pt, this message translates to:
  /// **'na semana passada'**
  String get statsPreviousWeek;

  /// No description provided for @statsPreviousMonth.
  ///
  /// In pt, this message translates to:
  /// **'no mês passado'**
  String get statsPreviousMonth;

  /// No description provided for @statsPreviousHalfYear.
  ///
  /// In pt, this message translates to:
  /// **'nos 6 meses anteriores'**
  String get statsPreviousHalfYear;

  /// No description provided for @statsGoalLine.
  ///
  /// In pt, this message translates to:
  /// **'A linha é sua meta de {goal} por dia: batida em {done} de {days} dias.'**
  String statsGoalLine(String goal, int done, int days);

  /// No description provided for @statsWhereTime.
  ///
  /// In pt, this message translates to:
  /// **'Onde foi o tempo'**
  String get statsWhereTime;

  /// No description provided for @statsByTask.
  ///
  /// In pt, this message translates to:
  /// **'Por tarefa'**
  String get statsByTask;

  /// No description provided for @statsByTag.
  ///
  /// In pt, this message translates to:
  /// **'Por tag'**
  String get statsByTag;

  /// No description provided for @statsOthers.
  ///
  /// In pt, this message translates to:
  /// **'Outros'**
  String get statsOthers;

  /// No description provided for @statsRoutines.
  ///
  /// In pt, this message translates to:
  /// **'Rotinas'**
  String get statsRoutines;

  /// No description provided for @statsRoutineOf.
  ///
  /// In pt, this message translates to:
  /// **'{done} de {total}'**
  String statsRoutineOf(int done, int total);

  /// No description provided for @statsRoutineLegend.
  ///
  /// In pt, this message translates to:
  /// **'Cheio é feito, vermelho é perdido, contorno é o que ainda vem.'**
  String get statsRoutineLegend;

  /// No description provided for @statsNoRoutines.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma rotina neste período.'**
  String get statsNoRoutines;

  /// No description provided for @statsPlannedDone.
  ///
  /// In pt, this message translates to:
  /// **'Previsto e realizado'**
  String get statsPlannedDone;

  /// No description provided for @statsTook.
  ///
  /// In pt, this message translates to:
  /// **'levou {done}, previsto {planned}'**
  String statsTook(String done, String planned);

  /// No description provided for @statsPlannedLegend.
  ///
  /// In pt, this message translates to:
  /// **'O traço marca o tempo previsto.'**
  String get statsPlannedLegend;

  /// No description provided for @statsNoPlanned.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma tarefa com tempo previsto teve foco neste período.'**
  String get statsNoPlanned;

  /// No description provided for @todayProgress.
  ///
  /// In pt, this message translates to:
  /// **'{done} de {total} feitas, faltam {left}'**
  String todayProgress(int done, int total, int left);

  /// No description provided for @todayAllDone.
  ///
  /// In pt, this message translates to:
  /// **'Tudo feito por hoje'**
  String get todayAllDone;

  /// No description provided for @tasksOpen.
  ///
  /// In pt, this message translates to:
  /// **'Abertas'**
  String get tasksOpen;

  /// No description provided for @tasksDone.
  ///
  /// In pt, this message translates to:
  /// **'Feitas'**
  String get tasksDone;

  /// No description provided for @tasksUpcoming.
  ///
  /// In pt, this message translates to:
  /// **'Próximos dias'**
  String get tasksUpcoming;

  /// No description provided for @tasksPausedGroup.
  ///
  /// In pt, this message translates to:
  /// **'Pausadas'**
  String get tasksPausedGroup;

  /// No description provided for @tasksNoRoutines.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma rotina ainda.'**
  String get tasksNoRoutines;

  /// No description provided for @tasksNoneDone.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma tarefa feita ainda.'**
  String get tasksNoneDone;

  /// No description provided for @taskSubtasksOf.
  ///
  /// In pt, this message translates to:
  /// **'{done} de {total} subtarefas'**
  String taskSubtasksOf(int done, int total);

  /// No description provided for @taskExpected.
  ///
  /// In pt, this message translates to:
  /// **'{time} previsto'**
  String taskExpected(String time);

  /// No description provided for @taskPriorityMeta.
  ///
  /// In pt, this message translates to:
  /// **'prioridade {label}'**
  String taskPriorityMeta(String label);

  /// No description provided for @pomodoroFocusOf.
  ///
  /// In pt, this message translates to:
  /// **'Foco {n} de {total}'**
  String pomodoroFocusOf(int n, int total);

  /// No description provided for @pomodoroEndsAt.
  ///
  /// In pt, this message translates to:
  /// **'termina às {time}'**
  String pomodoroEndsAt(String time);

  /// No description provided for @pomodoroSkipTo.
  ///
  /// In pt, this message translates to:
  /// **'Pular para {kind}'**
  String pomodoroSkipTo(String kind);

  /// No description provided for @taskFocused.
  ///
  /// In pt, this message translates to:
  /// **'{time} de foco'**
  String taskFocused(String time);

  /// No description provided for @taskUntil.
  ///
  /// In pt, this message translates to:
  /// **'até {time}'**
  String taskUntil(String time);

  /// No description provided for @whenFromToSentence.
  ///
  /// In pt, this message translates to:
  /// **'{when}, das {from} às {to}.'**
  String whenFromToSentence(String when, String from, String to);

  /// No description provided for @settingsThemeAndColor.
  ///
  /// In pt, this message translates to:
  /// **'Tema e cor'**
  String get settingsThemeAndColor;

  /// No description provided for @settingsMinutes.
  ///
  /// In pt, this message translates to:
  /// **'{count} min'**
  String settingsMinutes(int count);

  /// No description provided for @settingsFocusSection.
  ///
  /// In pt, this message translates to:
  /// **'Tarefas e foco'**
  String get settingsFocusSection;

  /// No description provided for @settingsPomodoroSummary.
  ///
  /// In pt, this message translates to:
  /// **'{focus} min de foco, {pause} de pausa'**
  String settingsPomodoroSummary(int focus, int pause);

  /// No description provided for @settingsReminders.
  ///
  /// In pt, this message translates to:
  /// **'Lembretes'**
  String get settingsReminders;

  /// No description provided for @settingsRemindersSummary.
  ///
  /// In pt, this message translates to:
  /// **'Dia inteiro às {hour}h, resumo diário {summary}'**
  String settingsRemindersSummary(int hour, String summary);

  /// No description provided for @settingsSummaryAt.
  ///
  /// In pt, this message translates to:
  /// **'às {hour}h'**
  String settingsSummaryAt(int hour);

  /// No description provided for @settingsSummaryOff.
  ///
  /// In pt, this message translates to:
  /// **'desligado'**
  String get settingsSummaryOff;

  /// No description provided for @accountConnect.
  ///
  /// In pt, this message translates to:
  /// **'Conectar conta'**
  String get accountConnect;

  /// No description provided for @accountConnectHint.
  ///
  /// In pt, this message translates to:
  /// **'Seus dados só estão neste aparelho'**
  String get accountConnectHint;

  /// No description provided for @syncDeviceSection.
  ///
  /// In pt, this message translates to:
  /// **'Este aparelho'**
  String get syncDeviceSection;

  /// No description provided for @settingsBehavior.
  ///
  /// In pt, this message translates to:
  /// **'Comportamento'**
  String get settingsBehavior;

  /// No description provided for @insightTitleWeek.
  ///
  /// In pt, this message translates to:
  /// **'Sua semana até aqui'**
  String get insightTitleWeek;

  /// No description provided for @insightTitleMonth.
  ///
  /// In pt, this message translates to:
  /// **'Seu mês até aqui'**
  String get insightTitleMonth;

  /// No description provided for @insightTitleHalfYear.
  ///
  /// In pt, this message translates to:
  /// **'Seus últimos 6 meses'**
  String get insightTitleHalfYear;

  /// No description provided for @insightMore.
  ///
  /// In pt, this message translates to:
  /// **'Conte mais'**
  String get insightMore;

  /// No description provided for @insightWeek.
  ///
  /// In pt, this message translates to:
  /// **'a semana'**
  String get insightWeek;

  /// No description provided for @insightMonth.
  ///
  /// In pt, this message translates to:
  /// **'o mês'**
  String get insightMonth;

  /// No description provided for @insightFocusUpA.
  ///
  /// In pt, this message translates to:
  /// **'Você focou {total}, {diff} a mais que {period} até aqui.'**
  String insightFocusUpA(String total, String diff, String period);

  /// No description provided for @insightFocusUpB.
  ///
  /// In pt, this message translates to:
  /// **'Bom ritmo: {total} de foco, {diff} a mais que {period} até aqui.'**
  String insightFocusUpB(String total, String diff, String period);

  /// No description provided for @insightFocusDownA.
  ///
  /// In pt, this message translates to:
  /// **'Você focou {total}, {diff} a menos que {period} até aqui.'**
  String insightFocusDownA(String total, String diff, String period);

  /// No description provided for @insightFocusDownB.
  ///
  /// In pt, this message translates to:
  /// **'Um pouco mais leve: {total} de foco, {diff} a menos que {period} até aqui.'**
  String insightFocusDownB(String total, String diff, String period);

  /// No description provided for @insightFocusSame.
  ///
  /// In pt, this message translates to:
  /// **'Você focou {total}, praticamente o mesmo que {period} até aqui.'**
  String insightFocusSame(String total, String period);

  /// No description provided for @insightFocusOnly.
  ///
  /// In pt, this message translates to:
  /// **'Você focou {total} até aqui.'**
  String insightFocusOnly(String total);

  /// No description provided for @insightDoneOnly.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Você concluiu 1 tarefa.} other{Você concluiu {count} tarefas.}}'**
  String insightDoneOnly(int count);

  /// No description provided for @insightDoneUp.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Você concluiu 1 tarefa} other{Você concluiu {count} tarefas}}, {diff} a mais que {period} até aqui.'**
  String insightDoneUp(int count, int diff, String period);

  /// No description provided for @insightDoneDown.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Você concluiu 1 tarefa} other{Você concluiu {count} tarefas}}, {diff} a menos que {period} até aqui.'**
  String insightDoneDown(int count, int diff, String period);

  /// No description provided for @insightEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Ainda tenho pouco para contar. Comece um foco ou conclua uma tarefa e eu mostro o que mudou.'**
  String get insightEmpty;

  /// No description provided for @insightLeadA.
  ///
  /// In pt, this message translates to:
  /// **'Quem puxou foi {tag}, com {time}.'**
  String insightLeadA(String tag, String time);

  /// No description provided for @insightLeadB.
  ///
  /// In pt, this message translates to:
  /// **'{tag} ficou na frente, com {time}.'**
  String insightLeadB(String tag, String time);

  /// No description provided for @insightLeadChanged.
  ///
  /// In pt, this message translates to:
  /// **'{tag} passou {other} e agora lidera, com {time}.'**
  String insightLeadChanged(String tag, String other, String time);

  /// No description provided for @insightTagUp.
  ///
  /// In pt, this message translates to:
  /// **'{tag} ganhou {diff} a mais que {period}.'**
  String insightTagUp(String tag, String diff, String period);

  /// No description provided for @insightTagDown.
  ///
  /// In pt, this message translates to:
  /// **'{tag} caiu de {before} para {time}.'**
  String insightTagDown(String tag, String before, String time);

  /// No description provided for @insightTagGone.
  ///
  /// In pt, this message translates to:
  /// **'{tag} teve {before} {period} e nada até agora.'**
  String insightTagGone(String tag, String before, String period);

  /// No description provided for @insightProjection.
  ///
  /// In pt, this message translates to:
  /// **'Nesse ritmo, {span} fecha em cerca de {time}, contra {before} {period}.'**
  String insightProjection(
    String span,
    String time,
    String before,
    String period,
  );

  /// No description provided for @insightGoalLeft.
  ///
  /// In pt, this message translates to:
  /// **'Faltam {time} para a meta de hoje.'**
  String insightGoalLeft(String time);

  /// No description provided for @insightGoalDone.
  ///
  /// In pt, this message translates to:
  /// **'A meta de hoje já está batida.'**
  String get insightGoalDone;

  /// No description provided for @insightEstimateOver.
  ///
  /// In pt, this message translates to:
  /// **'Suas tarefas levam {percent}% a mais que o previsto. Vale prever um tempo maior.'**
  String insightEstimateOver(int percent);

  /// No description provided for @insightEstimateOverTag.
  ///
  /// In pt, this message translates to:
  /// **'Em {tag}, as tarefas levam {percent}% a mais que o previsto. Vale prever um tempo maior.'**
  String insightEstimateOverTag(String tag, int percent);

  /// No description provided for @insightEstimateUnder.
  ///
  /// In pt, this message translates to:
  /// **'Suas tarefas levam {percent}% a menos que o previsto. Dá para prever um tempo menor.'**
  String insightEstimateUnder(int percent);

  /// No description provided for @insightEstimateUnderTag.
  ///
  /// In pt, this message translates to:
  /// **'Em {tag}, as tarefas levam {percent}% a menos que o previsto. Dá para prever um tempo menor.'**
  String insightEstimateUnderTag(String tag, int percent);

  /// No description provided for @insightRoutinePerfect.
  ///
  /// In pt, this message translates to:
  /// **'{task} está em dia: {count} de {count}.'**
  String insightRoutinePerfect(String task, int count);

  /// No description provided for @insightRoutineMissed.
  ///
  /// In pt, this message translates to:
  /// **'{task} ficou para trás em {missed} de {total} dias.'**
  String insightRoutineMissed(String task, int missed, int total);

  /// No description provided for @insightRoutineWeekday.
  ///
  /// In pt, this message translates to:
  /// **'O dia mais difícil de {task} é {weekday}.'**
  String insightRoutineWeekday(String task, String weekday);

  /// No description provided for @insightDayPart.
  ///
  /// In pt, this message translates to:
  /// **'Seu foco acontece mais {part, select, morning{de manhã} afternoon{à tarde} other{à noite}}: {percent}% do tempo.'**
  String insightDayPart(String part, int percent);

  /// No description provided for @insightOverdue.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 tarefa passou do prazo há mais de uma semana.} other{{count} tarefas passaram do prazo há mais de uma semana.}}'**
  String insightOverdue(int count);

  /// No description provided for @settingsSummarySection.
  ///
  /// In pt, this message translates to:
  /// **'Resumo diário'**
  String get settingsSummarySection;

  /// No description provided for @syncStatusReceivedAgo.
  ///
  /// In pt, this message translates to:
  /// **'Recebido {ago} · só recebendo'**
  String syncStatusReceivedAgo(String ago);

  /// No description provided for @syncSend.
  ///
  /// In pt, this message translates to:
  /// **'Enviar alterações deste computador'**
  String get syncSend;

  /// No description provided for @syncSendHint.
  ///
  /// In pt, this message translates to:
  /// **'Desligado, este computador só recebe: nada na nuvem muda por aqui'**
  String get syncSendHint;

  /// No description provided for @syncOpenBrowserAgain.
  ///
  /// In pt, this message translates to:
  /// **'Abrir o navegador de novo'**
  String get syncOpenBrowserAgain;

  /// No description provided for @syncFinishInBrowser.
  ///
  /// In pt, this message translates to:
  /// **'Termine o login no navegador e volte para cá.'**
  String get syncFinishInBrowser;

  /// No description provided for @desktopSection.
  ///
  /// In pt, this message translates to:
  /// **'Neste computador'**
  String get desktopSection;

  /// No description provided for @desktopKeepInTray.
  ///
  /// In pt, this message translates to:
  /// **'Continuar na barra ao fechar'**
  String get desktopKeepInTray;

  /// No description provided for @desktopKeepInTrayHint.
  ///
  /// In pt, this message translates to:
  /// **'Fechar a janela só esconde: o Pomodoro e os lembretes continuam'**
  String get desktopKeepInTrayHint;

  /// No description provided for @desktopReminders.
  ///
  /// In pt, this message translates to:
  /// **'Lembretes de tarefas'**
  String get desktopReminders;

  /// No description provided for @desktopRemindersHint.
  ///
  /// In pt, this message translates to:
  /// **'Desligue se o celular já avisa'**
  String get desktopRemindersHint;

  /// No description provided for @desktopOpen.
  ///
  /// In pt, this message translates to:
  /// **'Abrir o Cadence'**
  String get desktopOpen;

  /// No description provided for @desktopQuit.
  ///
  /// In pt, this message translates to:
  /// **'Sair'**
  String get desktopQuit;

  /// No description provided for @desktopSnooze10.
  ///
  /// In pt, this message translates to:
  /// **'Adiar 10 min'**
  String get desktopSnooze10;

  /// No description provided for @trayRunning.
  ///
  /// In pt, this message translates to:
  /// **'{kind} · faltam {minutes} min'**
  String trayRunning(String kind, int minutes);

  /// No description provided for @trayStart.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar {kind}'**
  String trayStart(String kind);

  /// No description provided for @trayNoTasks.
  ///
  /// In pt, this message translates to:
  /// **'Nada em aberto para hoje'**
  String get trayNoTasks;

  /// No description provided for @trayTasks.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 tarefa aberta hoje} other{{count} tarefas abertas hoje}}'**
  String trayTasks(int count);

  /// No description provided for @hubFocusOf.
  ///
  /// In pt, this message translates to:
  /// **'de {estimated} previstos'**
  String hubFocusOf(String estimated);

  /// No description provided for @hubRoutineDone.
  ///
  /// In pt, this message translates to:
  /// **'{done} de {total} feitas'**
  String hubRoutineDone(int done, int total);

  /// No description provided for @insightBehindTitle.
  ///
  /// In pt, this message translates to:
  /// **'O que ficou para trás'**
  String get insightBehindTitle;

  /// No description provided for @insightMissedTotal.
  ///
  /// In pt, this message translates to:
  /// **'{missed, plural, =1{1 de {total} tarefas previstas até aqui ficou sem fazer.} other{{missed} de {total} tarefas previstas até aqui ficaram sem fazer.}}'**
  String insightMissedTotal(int missed, int total);

  /// No description provided for @insightMissedTasks.
  ///
  /// In pt, this message translates to:
  /// **'Passou do dia: {names}.'**
  String insightMissedTasks(String names);

  /// No description provided for @insightMissedTasksMore.
  ///
  /// In pt, this message translates to:
  /// **'Passou do dia: {names} e mais {count}.'**
  String insightMissedTasksMore(String names, int count);

  /// No description provided for @statsFocus.
  ///
  /// In pt, this message translates to:
  /// **'Foco'**
  String get statsFocus;

  /// No description provided for @statsDone.
  ///
  /// In pt, this message translates to:
  /// **'Feitas'**
  String get statsDone;

  /// No description provided for @statsNotDone.
  ///
  /// In pt, this message translates to:
  /// **'Não feitas'**
  String get statsNotDone;

  /// No description provided for @statsNoFocus.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum foco registrado no período.'**
  String get statsNoFocus;

  /// No description provided for @manualTimeAlready.
  ///
  /// In pt, this message translates to:
  /// **'já registrado, às {time}'**
  String manualTimeAlready(String time);

  /// No description provided for @insightMissedTags.
  ///
  /// In pt, this message translates to:
  /// **'Você deixou de fazer tarefas de {tags}.'**
  String insightMissedTags(String tags);

  /// No description provided for @remindSentence.
  ///
  /// In pt, this message translates to:
  /// **'Lembrete: {what}.'**
  String remindSentence(String what);

  /// No description provided for @googleCalendarTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizar Google Agenda'**
  String get googleCalendarTitle;

  /// No description provided for @googleCalendarOff.
  ///
  /// In pt, this message translates to:
  /// **'Desligado'**
  String get googleCalendarOff;

  /// No description provided for @googleCalendarShown.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhuma agenda à mostra} =1{1 agenda à mostra} other{{count} agendas à mostra}}'**
  String googleCalendarShown(int count);

  /// No description provided for @googleCalendarSwitchHint.
  ///
  /// In pt, this message translates to:
  /// **'Mostra os eventos do Google na Agenda'**
  String get googleCalendarSwitchHint;

  /// No description provided for @googleCalendarNotice.
  ///
  /// In pt, this message translates to:
  /// **'É só para ver. Nada é criado, mudado ou apagado no seu Google Agenda, e suas tarefas não são enviadas para lá.'**
  String get googleCalendarNotice;

  /// No description provided for @googleCalendarNeedsAccount.
  ///
  /// In pt, this message translates to:
  /// **'Conecte sua conta Google para poder ligar.'**
  String get googleCalendarNeedsAccount;

  /// No description provided for @googleCalendarCalendars.
  ///
  /// In pt, this message translates to:
  /// **'Agendas à mostra'**
  String get googleCalendarCalendars;

  /// No description provided for @googleCalendarUpdated.
  ///
  /// In pt, this message translates to:
  /// **'Atualizado: {when}'**
  String googleCalendarUpdated(String when);

  /// No description provided for @googleCalendarLoading.
  ///
  /// In pt, this message translates to:
  /// **'Buscando os eventos…'**
  String get googleCalendarLoading;

  /// No description provided for @googleCalendarWaiting.
  ///
  /// In pt, this message translates to:
  /// **'Autorize na janela do Google que abriu.'**
  String get googleCalendarWaiting;

  /// No description provided for @googleCalendarRefresh.
  ///
  /// In pt, this message translates to:
  /// **'Atualizar agora'**
  String get googleCalendarRefresh;

  /// No description provided for @googleCalendarAuthorize.
  ///
  /// In pt, this message translates to:
  /// **'Autorizar de novo'**
  String get googleCalendarAuthorize;

  /// No description provided for @googleCalendarOffline.
  ///
  /// In pt, this message translates to:
  /// **'Sem internet. Continua mostrando o que já foi buscado.'**
  String get googleCalendarOffline;

  /// No description provided for @googleCalendarUnauthorized.
  ///
  /// In pt, this message translates to:
  /// **'O Google pediu a permissão de novo.'**
  String get googleCalendarUnauthorized;

  /// No description provided for @googleCalendarNotEnabled.
  ///
  /// In pt, this message translates to:
  /// **'O acesso ao Google Agenda ainda não foi ativado no projeto do Google deste app.'**
  String get googleCalendarNotEnabled;

  /// No description provided for @googleCalendarFailed.
  ///
  /// In pt, this message translates to:
  /// **'O Google não respondeu como esperado. Tente de novo mais tarde.'**
  String get googleCalendarFailed;

  /// No description provided for @googleEventUntitled.
  ///
  /// In pt, this message translates to:
  /// **'Ocupado'**
  String get googleEventUntitled;

  /// No description provided for @googleEventReadOnly.
  ///
  /// In pt, this message translates to:
  /// **'Evento do Google Agenda, só para consulta.'**
  String get googleEventReadOnly;

  /// No description provided for @googleEventLocation.
  ///
  /// In pt, this message translates to:
  /// **'Local'**
  String get googleEventLocation;

  /// No description provided for @googleEventImport.
  ///
  /// In pt, this message translates to:
  /// **'Importar para o Cadence'**
  String get googleEventImport;

  /// No description provided for @googleEventBecomesTask.
  ///
  /// In pt, this message translates to:
  /// **'Vira uma tarefa com o mesmo dia e horário.'**
  String get googleEventBecomesTask;

  /// No description provided for @googleEventBecomesRoutine.
  ///
  /// In pt, this message translates to:
  /// **'Vira uma tarefa com repetição ({rule}).'**
  String googleEventBecomesRoutine(String rule);

  /// No description provided for @googleEventOnlyThisDate.
  ///
  /// In pt, this message translates to:
  /// **'O Cadence não consegue repetir como este evento. Só esta data será importada.'**
  String get googleEventOnlyThisDate;

  /// No description provided for @googleEventReadingRepeat.
  ///
  /// In pt, this message translates to:
  /// **'Vendo como ele se repete…'**
  String get googleEventReadingRepeat;

  /// No description provided for @googleEventRepeatFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não deu para ver como ele se repete. Confira a internet e abra o evento de novo.'**
  String get googleEventRepeatFailed;

  /// No description provided for @googleBusy.
  ///
  /// In pt, this message translates to:
  /// **'Nesse horário você já tem {title}, das {start} às {end}.'**
  String googleBusy(String title, String start, String end);

  /// No description provided for @googleBusyMore.
  ///
  /// In pt, this message translates to:
  /// **'Nesse horário você já tem {title}, das {start} às {end}, e mais {count}.'**
  String googleBusyMore(int count, String title, String start, String end);

  /// No description provided for @repeatMonthly.
  ///
  /// In pt, this message translates to:
  /// **'Mensal'**
  String get repeatMonthly;

  /// No description provided for @repeatEveryMonths.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 mês} other{{count} meses}}'**
  String repeatEveryMonths(int count);

  /// No description provided for @googleCalendarName.
  ///
  /// In pt, this message translates to:
  /// **'Google Agenda'**
  String get googleCalendarName;

  /// No description provided for @repeatNever.
  ///
  /// In pt, this message translates to:
  /// **'Nunca'**
  String get repeatNever;

  /// No description provided for @agendaOpenDay.
  ///
  /// In pt, this message translates to:
  /// **'Abrir o dia'**
  String get agendaOpenDay;

  /// No description provided for @agendaEmptyDay.
  ///
  /// In pt, this message translates to:
  /// **'Nada neste dia.'**
  String get agendaEmptyDay;

  /// No description provided for @agendaUntimed.
  ///
  /// In pt, this message translates to:
  /// **'Sem horário · {count}'**
  String agendaUntimed(int count);

  /// No description provided for @agendaUntimedCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 item sem horário} other{{count} itens sem horário}}'**
  String agendaUntimedCount(int count);

  /// No description provided for @agendaDayItems.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{nada marcado} =1{1 item} other{{count} itens}}'**
  String agendaDayItems(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
