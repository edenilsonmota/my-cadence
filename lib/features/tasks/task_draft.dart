/// Estado do formulário de tarefa e conversão para as colunas do banco.
/// Puro, sem Flutter, para ser testado à parte da tela.
library;

import 'package:drift/drift.dart' show Value;

import '../../core/dates.dart';
import '../../core/recurrence.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import 'reminder_offsets.dart';

typedef ClockTime = ({int hour, int minute});

enum Repeat { nenhuma, diaria, semanal, mensal }

/// Evento do Google que virou esta tarefa e a partir de que dia ele some da
/// agenda.
typedef ImportedEvent = ({String key, DateTime from});

/// Hora usada quando a tarefa deixa de ser "dia inteiro" sem hora escolhida.
const defaultTime = (hour: 9, minute: 0);

int clockMinutes(ClockTime t) => t.hour * 60 + t.minute;

/// Hora a partir dos minutos do dia, presa entre 00:00 e 23:59.
ClockTime clockFromMinutes(int minutes) {
  final m = minutes.clamp(0, 1439);
  return (hour: m ~/ 60, minute: m % 60);
}

class TaskDraft {
  TaskDraft({
    this.title = '',
    this.notes = '',
    this.kind = TaskKind.simples,
    this.priority = 0,
    this.allDay = true,
    this.startDate,
    this.startTime,
    this.dueDate,
    this.dueTime,
    this.repeat = Repeat.nenhuma,
    this.interval = 1,
    Set<int>? weekdays,
    this.monthDay,
    this.until,
    this.skipMissed = true,
    int? reminderMinutesBefore,
    Set<int>? reminderOffsets,
    this.reminderMode = ReminderMode.notificacao,
    this.nagIntervalMinutes,
    this.estimatedMinutes,
    this.colorKey,
    this.iconKey,
    this.importedEvent,
    Set<String>? tagIds,
  }) : weekdays = weekdays ?? {},
       reminderOffsets =
           reminderOffsets ??
           (reminderMinutesBefore == null ? {} : {reminderMinutesBefore}),
       _reminderChosen =
           reminderOffsets != null || reminderMinutesBefore != null,
       tagIds = tagIds ?? {};

  /// Preenche o formulário a partir de uma tarefa existente.
  factory TaskDraft.fromTask(Task task, Set<String> tagIds) {
    final rule = task.recurrenceRule == null
        ? null
        : RecurrenceRule.parse(task.recurrenceRule!);
    ClockTime? timeOf(DateTime? d) =>
        d == null || !task.hasTime ? null : (hour: d.hour, minute: d.minute);
    final offsets = effectiveReminderOffsets(task);
    return TaskDraft(
      title: task.title,
      notes: task.notes ?? '',
      kind: task.kind,
      priority: task.priority,
      allDay: !task.hasTime,
      startDate: task.startAt == null ? null : startOfDay(task.startAt!),
      startTime: timeOf(task.startAt),
      dueDate: task.dueAt == null ? null : startOfDay(task.dueAt!),
      dueTime: timeOf(task.dueAt),
      repeat: switch (rule?.frequency) {
        null => Repeat.nenhuma,
        Frequency.daily => Repeat.diaria,
        Frequency.weekly => Repeat.semanal,
        Frequency.monthly => Repeat.mensal,
      },
      interval: rule?.interval ?? 1,
      weekdays: {...?rule?.weekdays},
      monthDay: rule?.monthDay,
      until: rule?.until,
      skipMissed: task.skipMissed,
      // Com hora e sem aviso foi escolha da pessoa; sem hora, ainda não.
      reminderOffsets: task.hasTime || offsets.isNotEmpty ? {...offsets} : null,
      reminderMode: task.reminderMode,
      nagIntervalMinutes: normalizeNagInterval(task.nagIntervalMinutes),
      estimatedMinutes: task.estimatedMinutes,
      colorKey: task.colorKey,
      iconKey: task.iconKey,
      tagIds: tagIds,
    );
  }

  String title;
  String notes;
  TaskKind kind;
  int priority;

  /// `true` = só datas, sem hora. Para trocar pelo formulário, use
  /// [setAllDay], que também ajusta os lembretes.
  bool allDay;

  /// Troca entre dia inteiro e com hora, mantendo só os lembretes que fazem
  /// sentido no novo modo ("5 min antes" não existe em tarefa de dia inteiro).
  void setAllDay(bool value) {
    if (value == allDay) return;
    allDay = value;
    if (value) {
      if (startDate == dueDate) startDate = null;
    } else if (!repeats && startDate != null) {
      startTime ??= defaultTime;
    } else if (!repeats && startTime != null) {
      startDate = dueDate;
    }
    if (!_reminderChosen) return suggestReminder();
    final had = reminderOffsets.isNotEmpty;
    final valid = (value ? allDayReminderChoices : timedReminderChoices)
        .toSet();
    reminderOffsets = reminderOffsets.where(valid.contains).toSet();
    // Quem tinha aviso continua com um.
    if (had && reminderOffsets.isEmpty) reminderOffsets = {0};
  }

  /// A pessoa já escolheu os avisos (ou não ter nenhum)?
  bool _reminderChosen;

  /// Enquanto ninguém escolheu: tarefa com hora avisa na hora; as outras, não.
  void suggestReminder() {
    if (_reminderChosen) return;
    reminderOffsets = day != null && !allDay ? {0} : {};
  }

  /// Marca ou desmarca uma antecedência.
  void toggleReminder(int minutes) {
    _reminderChosen = true;
    if (!reminderOffsets.remove(minutes)) reminderOffsets.add(minutes);
  }

  /// Não avisar (`null`), notificação ou alarme. Ligar sem antecedência
  /// escolhida avisa na hora.
  void setReminder(ReminderMode? mode) {
    _reminderChosen = true;
    if (mode == null) {
      reminderOffsets = {};
      return;
    }
    reminderMode = mode;
    if (reminderOffsets.isEmpty) reminderOffsets = {0};
  }

  bool get repeats => repeat != Repeat.nenhuma;
  DateTime? startDate;
  ClockTime? startTime;
  DateTime? dueDate;
  ClockTime? dueTime;

  // ── Quando ──

  /// Dia da tarefa: o prazo, ou o início se só ele existe.
  DateTime? get day => dueDate ?? startDate;

  /// Hora em que começa (com um horário só, é ele).
  ClockTime get begin => startTime ?? dueTime ?? defaultTime;

  /// Hora em que termina; `null` = um horário só, sem fim.
  ClockTime? get end {
    if (startTime == null || dueTime == null) return null;
    return !spansDays && dueTime == startTime ? null : dueTime;
  }

  /// Início e prazo em dias diferentes.
  bool get spansDays =>
      !repeats &&
      startDate != null &&
      dueDate != null &&
      !isSameDay(startDate!, dueDate!);

  /// Muda o dia. Sem dia não há hora, repetição nem lembrete; com início em
  /// outro dia, a distância até o prazo é mantida. Na rotina de vários dias
  /// da semana, vai para o primeiro dia dela a partir do escolhido.
  void setDay(DateTime? value) {
    if (value == null) {
      if (repeats) _stopRepeating();
      allDay = true;
      startDate = dueDate = null;
      startTime = dueTime = null;
      reminderOffsets = {};
      _reminderChosen = false;
      return;
    }
    var next = startOfDay(value);
    if (repeat == Repeat.semanal && weekdays.isNotEmpty) {
      if (weekdays.length == 1) {
        weekdays = {next.weekday};
      } else {
        while (!weekdays.contains(next.weekday)) {
          next = addDays(next, 1);
        }
      }
    }
    if (repeat == Repeat.mensal) monthDay = next.day;
    if (repeats) {
      startDate = null;
    } else if (startDate != null && dueDate != null) {
      // Diferença em UTC: não depende do horário de verão.
      final span = DateTime.utc(dueDate!.year, dueDate!.month, dueDate!.day)
          .difference(
            DateTime.utc(startDate!.year, startDate!.month, startDate!.day),
          )
          .inDays;
      startDate = addDays(next, -span);
    } else if (startDate != null) {
      startDate = null;
      dueTime = startTime ?? dueTime;
      startTime = null;
    }
    dueDate = next;
    if (until != null && until!.isBefore(next)) until = null;
  }

  /// Muda a hora de começar; com fim no mesmo dia, a duração é mantida.
  void setBegin(ClockTime value) {
    if (spansDays) {
      startTime = value;
    } else if (end case final oldEnd?) {
      final duration = clockMinutes(oldEnd) - clockMinutes(begin);
      startTime = value;
      dueTime = clockFromMinutes(clockMinutes(value) + duration);
    } else {
      dueDate ??= startDate;
      startDate = null;
      startTime = null;
      dueTime = value;
    }
  }

  /// Muda a hora de terminar; `null` (ou antes de começar) tira o fim.
  void setEnd(ClockTime? value) {
    if (spansDays) {
      if (value != null) dueTime = value;
      return;
    }
    final from = begin;
    dueDate ??= startDate;
    if (value == null || clockMinutes(value) <= clockMinutes(from)) {
      startDate = null;
      startTime = null;
      dueTime = from;
    } else {
      startDate = repeats ? null : dueDate;
      startTime = from;
      dueTime = value;
    }
  }

  /// Traz o início para o dia do prazo.
  void clearSpan() {
    startDate = null;
    startTime = null;
  }

  // ── Repetir ──

  /// Dias marcados na tela: "todo dia" marca os sete; a cada 2 dias ou mais,
  /// nenhum, porque os dias variam.
  Set<int> get shownWeekdays => switch (repeat) {
    Repeat.nenhuma => {},
    Repeat.diaria => interval == 1 ? {1, 2, 3, 4, 5, 6, 7} : {},
    Repeat.mensal => {},
    Repeat.semanal =>
      weekdays.isEmpty && day != null ? {day!.weekday} : weekdays,
  };

  void setRepeat(Repeat value, {required DateTime today}) {
    if (value == repeat) return;
    if (value == Repeat.nenhuma) return _stopRepeating();
    dueDate = startOfDay(day ?? today);
    startDate = null;
    repeat = value;
    interval = 1;
    weekdays = value == Repeat.semanal ? {dueDate!.weekday} : {};
    monthDay = value == Repeat.mensal ? dueDate!.day : null;
  }

  /// Marca ou desmarca um dia: nenhum = não repete; os sete = todo dia.
  void toggleWeekday(int weekday, {required DateTime today}) {
    final next = {...shownWeekdays};
    if (!next.remove(weekday)) next.add(weekday);
    if (next.isEmpty) return _stopRepeating();
    if (next.length == 7) return setRepeat(Repeat.diaria, today: today);
    final keepInterval = repeat == Repeat.semanal ? interval : 1;
    setRepeat(Repeat.semanal, today: today);
    dueDate ??= startOfDay(day ?? today);
    interval = keepInterval;
    weekdays = next;
    // A primeira vez cai sempre num dos dias marcados.
    var first = dueDate!;
    while (!next.contains(first.weekday)) {
      first = addDays(first, 1);
    }
    dueDate = first;
  }

  void _stopRepeating() {
    repeat = Repeat.nenhuma;
    interval = 1;
    weekdays = {};
    monthDay = null;
    until = null;
    startDate = !allDay && startTime != null ? dueDate : null;
  }

  /// Próximas datas (a primeira é a da própria tarefa).
  List<DateTime> upcoming(DateTime now, {int count = 3}) {
    final rule = recurrence;
    final result = <DateTime>[];
    DateTime? next = toFields(now).dueAt;
    while (next != null && result.length < count) {
      result.add(next);
      next = rule?.next(next);
    }
    return result;
  }

  Repeat repeat;
  int interval;
  Set<int> weekdays;

  /// Dia do mês da repetição mensal.
  int? monthDay;
  DateTime? until;
  bool skipMissed;

  /// Antecedências selecionadas em minutos (vazio = sem lembrete).
  Set<int> reminderOffsets;

  /// Atalho de compatibilidade para a menor antecedência selecionada.
  int? get reminderMinutesBefore {
    if (reminderOffsets.isEmpty) return null;
    final sorted = reminderOffsets.toList()..sort();
    return sorted.first;
  }

  set reminderMinutesBefore(int? value) {
    reminderOffsets = value == null ? {} : {value};
  }

  ReminderMode reminderMode;

  /// Intervalo em minutos para insistir se atrasar; `null` desliga.
  int? nagIntervalMinutes;
  int? estimatedMinutes;

  /// Chaves de cor e ícone; nulas = herdar (mãe, tag, tipo).
  String? colorKey;
  String? iconKey;
  Set<String> tagIds;

  /// Preenchido quando a tarefa vem de um evento do Google.
  ImportedEvent? importedEvent;

  RecurrenceRule? get recurrence => switch (repeat) {
    Repeat.nenhuma => null,
    Repeat.diaria => RecurrenceRule(
      frequency: Frequency.daily,
      interval: interval,
      until: until,
    ),
    Repeat.semanal => RecurrenceRule(
      frequency: Frequency.weekly,
      interval: interval,
      weekdays: weekdays,
      until: until,
    ),
    Repeat.mensal => RecurrenceRule(
      frequency: Frequency.monthly,
      interval: interval,
      monthDay: monthDay ?? day?.day,
      until: until,
    ),
  };

  /// Mensagem de erro para mostrar ao usuário, ou `null` se está válido.
  String? validate(DateTime now) {
    if (title.trim().isEmpty) return 'Informe o título.';
    if (interval < 1) return 'O intervalo da repetição deve ser ao menos 1.';
    final fields = toFields(now);
    final start = fields.startAt, due = fields.dueAt;
    if (start != null && due != null && start.isAfter(due)) {
      return 'O início deve ser antes do prazo.';
    }
    if (until != null && due != null && until!.isBefore(startOfDay(due))) {
      return 'A repetição termina antes da primeira vez.';
    }
    return null;
  }

  /// Colunas da tarefa. Recorrência sem prazo usa hoje como prazo; lembretes
  /// sem prazo nem início com hora são descartados.
  ///
  /// Na rotina o formulário mostra só "Começa" (o prazo da 1ª ocorrência) e,
  /// com hora, o horário de início e fim no mesmo dia: o início vira
  /// prazo + hora de início, e em dia inteiro não há início.
  TaskFields toFields(DateTime now) {
    DateTime? combine(DateTime? date, ClockTime? time) {
      if (date == null) return null;
      if (allDay) return startOfDay(date);
      final t = time ?? defaultTime;
      return DateTime(date.year, date.month, date.day, t.hour, t.minute);
    }

    final rule = recurrence;
    final dueDay = dueDate ?? (rule != null ? startOfDay(now) : null);
    final dueAt = combine(dueDay, dueTime);
    final startAt = rule == null
        ? combine(startDate, startTime)
        : allDay || startTime == null
        ? null
        : combine(dueDay, startTime);
    final trimmedNotes = notes.trim();
    final canRemind = dueAt != null || (!allDay && startAt != null);
    final encodedOffsets = canRemind
        ? encodeReminderOffsets(reminderOffsets)
        : null;
    final parsedOffsets = parseReminderOffsets(encodedOffsets);
    final primaryOffset = parsedOffsets.isEmpty ? null : parsedOffsets.first;
    final effectiveNag = primaryOffset == null
        ? null
        : normalizeNagInterval(nagIntervalMinutes);
    return TaskFields(
      title: title.trim(),
      notes: trimmedNotes.isEmpty ? null : trimmedNotes,
      kind: kind,
      priority: priority,
      hasTime: !allDay,
      startAt: startAt,
      dueAt: dueAt,
      recurrenceRule: rule?.toRule(),
      skipMissed: skipMissed,
      reminderMinutesBefore: primaryOffset,
      reminderOffsets: encodedOffsets,
      reminderMode: primaryOffset == null
          ? ReminderMode.notificacao
          : reminderMode,
      nagIntervalMinutes: effectiveNag,
      estimatedMinutes: estimatedMinutes,
      colorKey: colorKey,
      iconKey: iconKey,
    );
  }
}

/// Base dos lembretes: o início se tem hora, senão o prazo; em dia inteiro,
/// o dia do prazo às [allDayHour]. Mesma regra de `reminderBaseTime`.
DateTime? draftReminderBase(TaskFields f, {required int allDayHour}) {
  if (f.hasTime && f.startAt != null) return f.startAt;
  final due = f.dueAt;
  if (due == null) return null;
  return f.hasTime ? due : DateTime(due.year, due.month, due.day, allDayHour);
}

/// Quando cada lembrete escolhido vai tocar (na 1ª ocorrência), em ordem.
List<DateTime> draftReminderTimes(TaskFields f, {required int allDayHour}) {
  final base = draftReminderBase(f, allDayHour: allDayHour);
  if (base == null) return const [];
  final offsets = parseReminderOffsets(f.reminderOffsets);
  return [
    for (final m in offsets.reversed) base.subtract(Duration(minutes: m)),
  ];
}

/// Valores prontos para gravar na tabela `tasks`.
class TaskFields {
  const TaskFields({
    required this.title,
    required this.notes,
    required this.kind,
    required this.priority,
    required this.hasTime,
    required this.startAt,
    required this.dueAt,
    required this.recurrenceRule,
    this.skipMissed = true,
    required this.reminderMinutesBefore,
    this.reminderOffsets,
    this.reminderMode = ReminderMode.notificacao,
    this.nagIntervalMinutes,
    required this.estimatedMinutes,
    this.colorKey,
    this.iconKey,
  });

  final String title;
  final String? notes;
  final TaskKind kind;
  final int priority;
  final bool hasTime;
  final DateTime? startAt;
  final DateTime? dueAt;
  final String? recurrenceRule;
  final bool skipMissed;
  final int? reminderMinutesBefore;
  final String? reminderOffsets;
  final ReminderMode reminderMode;
  final int? nagIntervalMinutes;
  final int? estimatedMinutes;
  final String? colorKey;
  final String? iconKey;

  /// Aplica os campos numa tarefa existente (para `saveTask`).
  Task applyTo(Task task) => task.copyWith(
    title: title,
    notes: Value(notes),
    kind: kind,
    priority: priority,
    hasTime: hasTime,
    startAt: Value(startAt),
    dueAt: Value(dueAt),
    recurrenceRule: Value(recurrenceRule),
    skipMissed: skipMissed,
    reminderMinutesBefore: Value(reminderMinutesBefore),
    reminderOffsets: Value(reminderOffsets),
    reminderMode: reminderMode,
    nagIntervalMinutes: Value(nagIntervalMinutes),
    estimatedMinutes: Value(estimatedMinutes),
    colorKey: Value(colorKey),
    iconKey: Value(iconKey),
  );
}
