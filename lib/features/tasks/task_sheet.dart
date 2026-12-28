import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import '../../data/providers.dart';
import '../../data/repositories/tasks_repository.dart';
import '../../shared/widgets/appearance_badge.dart';
import '../../shared/widgets/appearance_picker.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/skeleton.dart';
import '../calendar/calendar_entries.dart' show defaultBlockDuration;
import '../google_calendar/google_calendar_providers.dart';
import 'alarm_diagnostics.dart';
import 'alarms.dart';
import 'hub/hub_stats.dart' show formatDuration;
import 'quick_tags.dart';
import 'reminder_offsets.dart';
import 'task_appearance.dart';
import 'task_draft.dart';
import 'task_draft_text.dart';
import 'task_labels.dart';
import 'task_providers.dart';
import 'templates.dart';
import 'widgets/tag_sheet.dart';

/// A folha de tarefa como página do roteador: sobe por cima da tela atual e
/// funciona também pelos links (widgets, compartilhar).
class TaskSheetPage extends Page<void> {
  const TaskSheetPage({required this.child, super.key});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => ModalBottomSheetRoute(
    settings: this,
    builder: (_) => child,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
  );
}

/// Os seis campos da tarefa, em lista; tocar em um abre só ele.
enum TaskField { when, repeat, remind, tags, priority, estimate }

/// Criar ou editar uma tarefa, numa folha só. Com [taskId], edita; com
/// [parentId], cria uma subtarefa.
class TaskSheet extends ConsumerStatefulWidget {
  const TaskSheet({
    this.taskId,
    this.field,
    this.parentId,
    this.dueToday = false,
    this.date,
    this.startAt,
    this.initialTitle,
    this.initialDraft,
    super.key,
  });

  final String? taskId;

  /// Abre já neste campo (tocar no lembrete nos detalhes da tarefa).
  final TaskField? field;
  final String? parentId;

  /// Nova tarefa já com prazo hoje.
  final bool dueToday;

  /// Nova tarefa de dia inteiro neste dia (agenda).
  final DateTime? date;

  /// Nova tarefa com hora: começa aqui e termina 1 h depois (toque longo na
  /// agenda).
  final DateTime? startAt;

  /// Título já digitado (link com `titulo`).
  final String? initialTitle;

  /// Rascunho pronto (texto compartilhado).
  final TaskDraft? initialDraft;

  @override
  ConsumerState<TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends ConsumerState<TaskSheet> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _titleFocus = FocusNode();
  TaskDraft? _draft;
  Task? _original;

  late TaskField? _field = widget.field;
  bool _saving = false;
  bool _canUseFullScreenIntent = true;
  String? _error;

  /// O teclado só sobe sozinho ao abrir a folha, não ao voltar de um campo.
  late bool _autofocus = !_editing;

  bool get _editing => widget.taskId != null;
  DateTime get _today => ref.read(todayProvider);

  @override
  void initState() {
    super.initState();
    if (_editing) {
      _load();
    } else if (widget.initialDraft case final draft?) {
      _draft = draft;
      _title.text = draft.title;
      _notes.text = draft.notes;
    } else {
      _title.text = widget.initialTitle ?? '';
      final start = widget.startAt;
      final end = start?.add(const Duration(hours: 1));
      _draft = start != null && end != null
          ? TaskDraft(
              allDay: false,
              startDate: startOfDay(start),
              startTime: (hour: start.hour, minute: start.minute),
              dueDate: startOfDay(end),
              dueTime: (hour: end.hour, minute: end.minute),
            )
          : TaskDraft(
              dueDate: widget.dueToday
                  ? _today
                  : widget.date == null
                  ? null
                  : startOfDay(widget.date!),
            );
      _draft!.suggestReminder();
    }
  }

  Future<void> _load() async {
    // Repositórios lidos antes dos awaits (a tela pode sair no meio).
    final repo = ref.read(tasksRepositoryProvider);
    final task = await repo.getTask(widget.taskId!);
    final tags = await repo.watchTagsOfTask(widget.taskId!).first;
    if (!mounted) return;
    if (task == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _original = task;
      _draft = TaskDraft.fromTask(task, {for (final t in tags) t.id});
      _title.text = task.title;
      _notes.text = task.notes ?? '';
    });
    if (task.reminderMode == ReminderMode.alarme) {
      await _refreshFullScreenIntent();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  Future<void> _refreshFullScreenIntent() async {
    final granted = await ref
        .read(alarmSchedulerProvider)
        .canUseFullScreenIntent();
    if (mounted) setState(() => _canUseFullScreenIntent = granted);
  }

  Future<void> _requestFullScreenIntent() async {
    final granted = await ref
        .read(alarmSchedulerProvider)
        .requestFullScreenIntentPermission();
    if (mounted) setState(() => _canUseFullScreenIntent = granted);
  }

  void _edit(void Function(TaskDraft d) change) => setState(() {
    _error = null;
    change(_draft!);
  });

  void _open(TaskField field) {
    _dropFocus();
    setState(() {
      _field = field;
      _autofocus = false;
    });
  }

  /// Do campo aberto, volta para a lista.
  void _closeField() => setState(() => _field = null);

  // ─── Salvar ────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (_saving) return;
    final parsed = _editing
        ? (title: _title.text, tags: const <String>[])
        : parseQuickTags(_title.text);
    final draft = _draft!
      ..title = parsed.title
      ..notes = _notes.text;
    final error = draft.validate(_today);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(tasksRepositoryProvider);
    final settings = ref.read(settingsRepositoryProvider);
    final scheduler = ref.read(alarmSchedulerProvider);
    final f = draft.toFields(_today);
    final String id;
    if (_original case final original?) {
      id = original.id;
      await repo.saveTask(f.applyTo(original));
    } else {
      id = await repo.createTask(
        title: f.title,
        parentId: widget.parentId,
        kind: f.kind,
        notes: f.notes,
        priority: f.priority,
        startAt: f.startAt,
        dueAt: f.dueAt,
        hasTime: f.hasTime,
        recurrenceRule: f.recurrenceRule,
        skipMissed: f.skipMissed,
        reminderMinutesBefore: f.reminderMinutesBefore,
        reminderOffsets: f.reminderOffsets,
        reminderMode: f.reminderMode,
        nagIntervalMinutes: f.nagIntervalMinutes,
        estimatedMinutes: f.estimatedMinutes,
        colorKey: f.colorKey,
        iconKey: f.iconKey,
      );
    }
    await repo.setTaskTags(id, {
      ...draft.tagIds,
      ...await _typedTagIds(repo, parsed.tags),
    });
    if (draft.importedEvent case final event? when !_editing) {
      // Sincroniza: o evento some da agenda em todos os aparelhos.
      await settings.setString(
        '${GoogleCalendarKeys.importPrefix}${event.key}',
        importLinkValue(id, event.from),
      );
    }
    if (f.reminderOffsets != null) {
      // Android 13+ e iOS pedem permissão para notificar; pergunta na hora em
      // que o primeiro lembrete é criado.
      await scheduler.requestPermission();
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// Ids das `#tags` digitadas no título (cria as que não existem).
  Future<Set<String>> _typedTagIds(
    TasksRepository repo,
    List<String> names,
  ) async {
    if (names.isEmpty) return {};
    final matched = matchQuickTags(names, {
      for (final t in await repo.watchTags().first) t.name: t.id,
    });
    return {
      for (final MapEntry(key: name, value: id) in matched.entries)
        id ?? await repo.createTag(name: name, colorKey: 'azul'),
    };
  }

  /// Abre a lista de modelos por cima; ao escolher, fecha esta folha.
  Future<void> _useTemplate() async {
    _dropFocus();
    final navigator = Navigator.of(context);
    await showTemplatePicker(context, beforeCreate: navigator.pop);
  }

  // ─── Tela ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final available = media.size.height - media.viewPadding.top - keyboard;
    final draft = _draft;
    final maxHeight = math.min(680.0, available * 0.94);
    return PopScope(
      canPop: _field == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeField();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: maxHeight,
            maxHeight: maxHeight,
          ),
          child: draft == null
              ? const SkeletonPage()
              : SafeArea(top: false, child: _content(context, draft)),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, TaskDraft d) {
    final space = context.space;
    final body = switch (_field) {
      final field? => _panel(context, d, field),
      null => _details(context, d),
    };
    final scroll = SingleChildScrollView(
      key: ValueKey(_field),
      padding: EdgeInsets.symmetric(horizontal: space.xl),
      child: body,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field == null ? _titleRow(context, d) : _panelTitle(context, _field!),
        Expanded(child: scroll),
        _footer(context, d),
      ],
    );
  }

  Widget _titleRow(BuildContext context, TaskDraft d) {
    final l10n = context.l10n;
    final space = context.space;
    final hasTemplates =
        !_editing && (ref.watch(templatesProvider).value?.isNotEmpty ?? false);
    return Padding(
      padding: EdgeInsets.fromLTRB(space.xl, space.xl, space.xl, space.sm),
      child: Row(
        children: [
          _AppearanceButton(
            draft: d,
            parentId: _original?.parentId ?? widget.parentId,
            onChanged: (c) => _edit((d) {
              d.colorKey = c.colorKey;
              d.iconKey = c.iconKey;
            }),
          ),
          SizedBox(width: space.md),
          Expanded(
            child: TextField(
              controller: _title,
              focusNode: _titleFocus,
              autofocus: _autofocus,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              style: context.text.headlineMedium,
              decoration: _bare(context, l10n.quickAddHint),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              // Enter fecha o teclado e mostra a lista.
              onEditingComplete: _dropFocus,
            ),
          ),
          if (hasTemplates)
            IconButton(
              tooltip: l10n.templateUse,
              icon: const Icon(AppIcons.template),
              onPressed: _useTemplate,
            ),
        ],
      ),
    );
  }

  Widget _panelTitle(BuildContext context, TaskField field) => Padding(
    padding: EdgeInsets.fromLTRB(
      context.space.sm,
      context.space.lg,
      context.space.xl,
      context.space.md,
    ),
    child: Row(
      children: [
        IconButton(
          tooltip: context.l10n.actionBack,
          icon: const Icon(AppIcons.chevronLeft, size: AppIconSize.action),
          onPressed: _closeField,
        ),
        Expanded(
          child: Text(
            _fieldName(field),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.headlineMedium,
          ),
        ),
      ],
    ),
  );

  Widget _details(BuildContext context, TaskDraft d) => Column(
    children: [
      Padding(
        // Alinhado com o título, à direita do ícone.
        padding: const EdgeInsets.only(left: 60),
        child: TextField(
          controller: _notes,
          minLines: 1,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          style: context.text.bodyLarge,
          decoration: _bare(context, context.l10n.notesHint),
        ),
      ),
      SizedBox(height: context.space.sm),
      for (final field in TaskField.values)
        FieldValueRow(
          icon: _fieldIcon(field),
          label: _fieldName(field),
          value: _value(field, d),
          active: _isSet(field, d),
          onTap: () => _open(field),
        ),
    ],
  );

  Widget _footer(BuildContext context, TaskDraft d) {
    final l10n = context.l10n;
    final space = context.space;
    final colors = context.colors;
    final shape = RoundedRectangleBorder(borderRadius: context.radius.lgAll);
    const height = Size(116, 52);
    final sentence = _error ?? _sentence(d);
    return Padding(
      padding: EdgeInsets.fromLTRB(space.xl, space.md, space.xl, space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            sentence,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyMedium!.copyWith(
              color: _error != null ? colors.error : colors.onSurfaceVariant,
            ),
          ),
          if (_field == null || _field == TaskField.when)
            _BusyHint(draft: d, taskId: widget.taskId, today: _today),
          SizedBox(height: space.md),
          if (_field != null)
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: height, shape: shape),
              onPressed: _closeField,
              child: Text(l10n.actionDone),
            )
          else
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: height, shape: shape),
              onPressed: _saving ? null : _save,
              child: Text(_editing ? l10n.actionSave : l10n.tasksCreate),
            ),
        ],
      ),
    );
  }

  // ─── Textos de cada campo ──────────────────────────────────────────────────

  IconData _fieldIcon(TaskField field) => switch (field) {
    TaskField.when => AppIcons.date,
    TaskField.repeat => AppIcons.repeat,
    TaskField.remind =>
      _draft?.reminderMode == ReminderMode.alarme &&
              _draft!.reminderOffsets.isNotEmpty
          ? AppIcons.alarm
          : AppIcons.notification,
    TaskField.tags => AppIcons.tag,
    TaskField.priority => AppIcons.priority,
    TaskField.estimate => AppIcons.time,
  };

  String _fieldName(TaskField field) {
    final l10n = context.l10n;
    return switch (field) {
      TaskField.when => l10n.fieldWhen,
      TaskField.repeat => l10n.fieldRepeat,
      TaskField.remind => l10n.fieldRemind,
      TaskField.tags => l10n.fieldTags,
      TaskField.priority => l10n.fieldPriority,
      TaskField.estimate => l10n.fieldEstimatedTime,
    };
  }

  bool _isSet(TaskField field, TaskDraft d) => switch (field) {
    TaskField.when => d.day != null,
    TaskField.repeat => d.repeats,
    TaskField.remind => d.reminderOffsets.isNotEmpty,
    TaskField.tags => d.tagIds.isNotEmpty,
    TaskField.priority => d.priority > 0,
    TaskField.estimate => d.estimatedMinutes != null,
  };

  String _value(TaskField field, TaskDraft d) {
    final l10n = context.l10n;
    final lang = context.lang;
    switch (field) {
      case TaskField.when:
        return d.day == null
            ? l10n.fieldNoDate
            : draftWhenLabel(d, _today, lang: lang);
      case TaskField.repeat:
        return draftRepeatLabel(d, l10n, lang: lang);
      case TaskField.remind:
        final offsets = d.reminderOffsets;
        final text = switch (offsets.length) {
          0 => l10n.remindersNone,
          1 => _offsetLabel(offsets.single, d),
          final n => l10n.remindersCount(n),
        };
        return offsets.isNotEmpty && d.reminderMode == ReminderMode.alarme
            ? '$text · ${l10n.reminderModeAlarm}'
            : text;
      case TaskField.tags:
        final names = [
          for (final t in ref.watch(tagsProvider).value ?? const <Tag>[])
            if (d.tagIds.contains(t.id)) t.name,
        ];
        return names.isEmpty ? l10n.tagsNoneSelected : names.join(', ');
      case TaskField.priority:
        return priorityLabel(d.priority, l10n);
      case TaskField.estimate:
        return _duration(d.estimatedMinutes);
    }
  }

  String _duration(int? minutes) => minutes == null || minutes == 0
      ? context.l10n.reminderNone
      : formatDuration(Duration(minutes: minutes));

  String _offsetLabel(int minutes, TaskDraft d) => minutes == 0 && d.allDay
      ? context.l10n.reminderSameDay
      : reminderOffsetLabel(minutes, context.l10n, allDay: d.allDay);

  int get _allDayHour =>
      ref.watch(allDayReminderHourProvider).value ?? allDayReminderHour;

  /// A frase de baixo: o que vai acontecer com as escolhas atuais.
  String _sentence(TaskDraft d) {
    final l10n = context.l10n;
    final lang = context.lang;
    switch (_field) {
      case TaskField.repeat:
        return draftUpcomingSentence(d, _today, l10n, lang: lang);
      case TaskField.remind:
        return draftRemindersSentence(
          d,
          _today,
          l10n,
          lang: lang,
          allDayHour: _allDayHour,
        );
      case TaskField.tags || TaskField.priority || TaskField.estimate:
        return _value(_field!, d);
      case TaskField.when || null:
        final when = draftWhenSentence(d, _today, l10n, lang: lang);
        if (_field != null || d.reminderOffsets.isEmpty) return when;
        final what = _value(TaskField.remind, d).toLowerCase();
        return '$when ${l10n.remindSentence(what)}';
    }
  }

  // ─── Um campo por vez ──────────────────────────────────────────────────────

  Widget _panel(BuildContext context, TaskDraft d, TaskField field) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: switch (field) {
      TaskField.when => _whenPanel(context, d),
      TaskField.repeat => _repeatPanel(context, d),
      TaskField.remind => _remindPanel(context, d),
      TaskField.tags => _tagsPanel(context, d),
      TaskField.priority => [
        for (var p = 0; p < priorityLabels.length; p++)
          ChoiceRow(
            label: priorityLabel(p, context.l10n),
            selected: d.priority == p,
            onTap: () => _edit((d) => d.priority = p),
          ),
      ],
      TaskField.estimate => _estimatePanel(context, d),
    },
  );

  Future<void> _pickDate(
    DateTime? current,
    void Function(TaskDraft d, DateTime date) apply, {
    DateTime? first,
  }) async {
    _dropFocus();
    final firstDate = first ?? DateTime(2000);
    var initial = current ?? _today;
    if (initial.isBefore(firstDate)) initial = firstDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) _edit((d) => apply(d, picked));
  }

  Future<void> _pickTime(
    ClockTime current,
    void Function(TaskDraft d, ClockTime time) apply,
  ) async {
    _dropFocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked != null && mounted) {
      _edit((d) => apply(d, (hour: picked.hour, minute: picked.minute)));
    }
  }

  List<Widget> _whenPanel(BuildContext context, TaskDraft d) {
    final l10n = context.l10n;
    final lang = context.lang;
    final today = _today;
    final monday = addDays(today, 8 - today.weekday);
    final tomorrow = addDays(today, 1);
    final day = d.day;
    final shortcuts = [
      (today, l10n.quickDateToday),
      (tomorrow, l10n.quickDateTomorrow),
      // No domingo, a próxima segunda já é "Amanhã".
      if (!isSameDay(monday, tomorrow)) (monday, l10n.whenNextMonday),
    ];
    final other = day != null && !shortcuts.any((s) => isSameDay(s.$1, day));
    final noTime = day == null || d.allDay;
    final begin = d.begin;
    final end = d.end;
    final beginMinutes = clockMinutes(begin);
    // Sem fim, o primeiro "+" cria um bloco de meia hora.
    final endMinutes = end == null ? beginMinutes : clockMinutes(end);
    final minEnd = d.spansDays ? 0 : beginMinutes;
    return [
      for (final (date, label) in shortcuts)
        ChoiceRow(
          label: label,
          detail: formatDate(date, today, lang: lang),
          selected: day != null && isSameDay(day, date),
          onTap: () => _edit((d) => d.setDay(date)),
        ),
      ChoiceRow(
        label: l10n.whenOtherDate,
        detail: other ? formatDate(day, today, lang: lang) : l10n.actionChoose,
        selected: other,
        onTap: () => _pickDate(day, (d, date) => d.setDay(date)),
      ),
      ChoiceRow(
        label: l10n.fieldNoDate,
        selected: day == null,
        onTap: () => _edit((d) => d.setDay(null)),
      ),
      if (d.spansDays)
        SwitchRow(
          label: l10n.whenSpanStart,
          detail: formatDate(d.startDate!, today, lang: lang),
          value: true,
          onChanged: (_) => _edit((d) => d.clearSpan()),
        ),
      Dimmed(
        dimmed: day == null,
        child: SwitchRow(
          label: l10n.fieldAllDay,
          detail: l10n.allDayHint,
          value: d.allDay,
          onChanged: (v) => _edit((d) => d.setAllDay(v)),
        ),
      ),
      Dimmed(
        dimmed: noTime,
        child: StepperRow(
          label: l10n.repeatStarts,
          value: noTime ? '' : clockLabel(begin),
          onDecrease: beginMinutes == 0
              ? null
              : () => _edit(
                  (d) => d.setBegin(clockFromMinutes(beginMinutes - 30)),
                ),
          onIncrease: beginMinutes >= 1410
              ? null
              : () => _edit(
                  (d) => d.setBegin(clockFromMinutes(beginMinutes + 30)),
                ),
          onTapValue: () => _pickTime(begin, (d, t) => d.setBegin(t)),
        ),
      ),
      Dimmed(
        dimmed: noTime,
        child: StepperRow(
          label: l10n.repeatEnds,
          value: noTime
              ? ''
              : end == null
              ? l10n.whenNoEnd
              : clockLabel(end),
          onDecrease: endMinutes <= minEnd
              ? null
              : () => _edit((d) => d.setEnd(clockFromMinutes(endMinutes - 30))),
          onIncrease: endMinutes >= 1439
              ? null
              : () => _edit((d) => d.setEnd(clockFromMinutes(endMinutes + 30))),
          onTapValue: () => _pickTime(
            end ?? clockFromMinutes(beginMinutes + 60),
            (d, t) => d.setEnd(t),
          ),
        ),
      ),
    ];
  }

  List<Widget> _repeatPanel(BuildContext context, TaskDraft d) {
    final l10n = context.l10n;
    final space = context.space;
    final today = _today;
    final noWeekdays =
        d.repeat == Repeat.mensal ||
        d.repeat == Repeat.diaria && d.interval > 1;
    void step(int by) => _edit(
      (d) => d.interval = (d.interval + by).clamp(1, math.max(99, d.interval)),
    );
    return [
      SegmentRow<Repeat>(
        options: [
          (Repeat.nenhuma, l10n.repeatNever),
          (Repeat.diaria, l10n.repeatDaily),
          (Repeat.semanal, l10n.repeatWeekly),
          (Repeat.mensal, l10n.repeatMonthly),
        ],
        selected: d.repeat,
        onSelected: (r) => _edit((d) => d.setRepeat(r, today: today)),
      ),
      SizedBox(height: space.lg),
      // Continua tocável: marcar um dia troca para "Alguns dias".
      Opacity(
        opacity: noWeekdays ? 0.4 : 1,
        child: WeekdayRow(
          selected: d.shownWeekdays,
          onToggle: (day) => _edit((d) => d.toggleWeekday(day, today: today)),
        ),
      ),
      SizedBox(height: space.md),
      Dimmed(
        dimmed: !d.repeats,
        child: Column(
          children: [
            StepperRow(
              label: l10n.repeatEvery,
              value: switch (d.repeat) {
                Repeat.diaria => l10n.repeatEveryDays(d.interval),
                Repeat.mensal => l10n.repeatEveryMonths(d.interval),
                _ => l10n.repeatEveryWeeks(d.interval),
              },
              onDecrease: d.interval > 1 ? () => step(-1) : null,
              onIncrease: () => step(1),
            ),
            SwitchRow(
              label: l10n.repeatHasEnd,
              detail: d.until == null
                  ? l10n.repeatEndsOff
                  : l10n.repeatEndsOn(
                      formatDate(d.until!, today, lang: context.lang),
                    ),
              value: d.until != null,
              onChanged: (on) => on
                  ? _pickDate(
                      addDays(
                        d.day ?? today,
                        d.repeat == Repeat.mensal ? 365 : 30,
                      ),
                      (d, date) => d.until = date,
                      first: d.day,
                    )
                  : _edit((d) => d.until = null),
            ),
            SwitchRow(
              label: l10n.repeatSkipMissed,
              detail: l10n.repeatSkipMissedHint,
              value: d.skipMissed,
              onChanged: (v) => _edit((d) => d.skipMissed = v),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _remindPanel(BuildContext context, TaskDraft d) {
    final l10n = context.l10n;
    final space = context.space;
    if (d.day == null) return [_Hint(l10n.remindersNeedDate)];
    final base = draftReminderBase(d.toFields(_today), allDayHour: _allDayHour);
    final none = d.reminderOffsets.isEmpty;
    final alarm = d.reminderMode == ReminderMode.alarme;
    final diagnostics =
        ref.watch(alarmDiagnosticsProvider).value ?? AlarmDiagnostics.allGood;
    return [
      if (!none && diagnostics.hasBlockingIssueFor(d.reminderMode))
        _Banner(
          tones: context.palette.danger,
          icon: AppIcons.diagnostics,
          message: l10n.formDiagnosticsWarning,
          action: l10n.formDiagnosticsAction,
          onAction: () async {
            await context.push(Routes.alarmDiagnostics);
            if (mounted) ref.invalidate(alarmDiagnosticsProvider);
          },
        ),
      if (!none && alarm && !_canUseFullScreenIntent)
        _Banner(
          tones: context.palette.warning,
          icon: AppIcons.alarm,
          message: l10n.reminderFullScreenBanner,
          action: l10n.reminderAllowFullScreen,
          onAction: _requestFullScreenIntent,
        ),
      SegmentRow<ReminderMode?>(
        options: [
          (null, l10n.remindAgainNo),
          for (final m in ReminderMode.values) (m, m.labelFor(l10n)),
        ],
        selected: none ? null : d.reminderMode,
        onSelected: (mode) {
          _edit((d) => d.setReminder(mode));
          if (mode == ReminderMode.alarme) _refreshFullScreenIntent();
        },
      ),
      SizedBox(height: space.sm),
      _Hint(
        none
            ? l10n.remindersNoneSentence
            : alarm
            ? l10n.reminderModeAlarmHint
            : l10n.reminderModeNotificationHint,
      ),
      SizedBox(height: space.md),
      Dimmed(
        dimmed: none,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final minutes in reminderChoicesFor(
              allDay: d.allDay,
              selected: d.reminderOffsets,
            ))
              ChoiceRow(
                multiple: true,
                label: _offsetLabel(minutes, d),
                detail: base == null
                    ? null
                    : reminderTimeLabel(
                        base.subtract(Duration(minutes: minutes)),
                        base,
                        lang: context.lang,
                      ),
                selected: d.reminderOffsets.contains(minutes),
                onTap: () => _edit((d) => d.toggleReminder(minutes)),
              ),
            SizedBox(height: space.xl),
            _Hint(l10n.remindAgainEvery),
            SizedBox(height: space.sm),
            SegmentRow<int?>(
              options: [
                for (final m in nagChoicesFor(d.nagIntervalMinutes))
                  (m, m == null ? l10n.remindAgainNo : l10n.minutesShort(m)),
              ],
              selected: d.nagIntervalMinutes,
              onSelected: (m) => _edit((d) => d.nagIntervalMinutes = m),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _tagsPanel(BuildContext context, TaskDraft d) => [
    for (final tag in ref.watch(tagsProvider).value ?? const <Tag>[])
      ChoiceRow(
        multiple: true,
        label: tag.name,
        dotColor: context.palette.byName(tag.colorKey).strong,
        selected: d.tagIds.contains(tag.id),
        onTap: () => _edit(
          (d) => d.tagIds = d.tagIds.contains(tag.id)
              ? ({...d.tagIds}..remove(tag.id))
              : {...d.tagIds, tag.id},
        ),
      ),
    SizedBox(height: context.space.sm),
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        icon: const Icon(AppIcons.add),
        label: Text(context.l10n.tagNew),
        onPressed: _createTag,
      ),
    ),
  ];

  Future<void> _createTag() async {
    // Lido antes do diálogo: ver CLAUDE.md.
    final repo = ref.read(tasksRepositoryProvider);
    final existing = ref.read(tagsProvider).value ?? const <Tag>[];
    final created = await showTagSheet(
      context,
      existingNames: [for (final t in existing) t.name],
    );
    if (created == null) return;
    final id = await repo.createTag(
      name: created.name,
      colorKey: created.colorKey,
    );
    if (mounted) _edit((d) => d.tagIds = {...d.tagIds, id});
  }

  List<Widget> _estimatePanel(BuildContext context, TaskDraft d) {
    final minutes = d.estimatedMinutes ?? 0;
    void set(int value) =>
        _edit((d) => d.estimatedMinutes = value <= 0 ? null : value);
    return [
      for (final m in const [0, 30, 60, 120])
        ChoiceRow(
          label: _duration(m),
          selected: minutes == m,
          onTap: () => set(m),
        ),
      StepperRow(
        label: context.l10n.estimateOther,
        value: _duration(minutes),
        onDecrease: minutes > 0 ? () => set(minutes - 15) : null,
        onIncrease: () => set(minutes + 15),
      ),
    ];
  }
}

/// Campo de texto sem caixa, só o texto sobre a folha.
InputDecoration _bare(BuildContext context, String hint) => InputDecoration(
  hintText: hint,
  hintStyle: TextStyle(color: context.colors.onSurfaceVariant),
  filled: false,
  isDense: true,
  contentPadding: EdgeInsets.symmetric(vertical: context.space.sm),
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
);

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.text.bodyMedium!.copyWith(
      color: context.colors.onSurfaceVariant,
    ),
  );
}

/// Ícone e cor da tarefa; o toque abre o seletor.
class _AppearanceButton extends ConsumerWidget {
  const _AppearanceButton({
    required this.draft,
    required this.parentId,
    required this.onChanged,
  });

  final TaskDraft draft;
  final String? parentId;
  final ValueChanged<AppearanceChoice> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolver = ref.watch(appearanceResolverProvider);
    final tags = ref.watch(tagsProvider).value ?? const <Tag>[];
    // O que valeria sem escolha própria: mãe, 1ª tag escolhida, padrão.
    final parent = parentId == null
        ? null
        : (ref.watch(allTasksProvider).value ?? const <Task>[])
              .where((t) => t.id == parentId)
              .firstOrNull;
    final firstTag = tags.where((t) => draft.tagIds.contains(t.id)).firstOrNull;
    final inheritedColor = parent != null && parent.colorKey != null
        ? resolver.colorKeyOf(parent)
        : firstTag?.colorKey ?? defaultColorKeyFor(repeats: draft.repeats);
    final inheritedIcon = parent == null
        ? AppIcons.taskDefault(repeats: draft.repeats)
        : AppIcons.of(resolver.iconKeyOf(parent));
    return Tooltip(
      message: context.l10n.fieldIconAndColor,
      child: InkWell(
        borderRadius: context.radius.lgAll,
        onTap: () async {
          final choice = await showAppearancePicker(
            context,
            colorKey: draft.colorKey,
            iconKey: draft.iconKey,
            inheritedColor: inheritedColor,
            inheritedIcon: inheritedIcon,
          );
          if (choice != null) onChanged(choice);
        },
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: AppearanceBadge(
              colorKey: draft.colorKey ?? inheritedColor,
              icon: IconCatalog.tryIcon(draft.iconKey) ?? inheritedIcon,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Nesse horário você já tem…": só avisa, não impede de criar.
class _BusyHint extends ConsumerWidget {
  const _BusyHint({
    required this.draft,
    required this.taskId,
    required this.today,
  });

  final TaskDraft draft;
  final String? taskId;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (draft.allDay || draft.day == null || draft.spansDays) {
      return const SizedBox.shrink();
    }
    final fields = draft.toFields(today);
    final start = fields.startAt ?? fields.dueAt!;
    final due = fields.dueAt ?? start;
    final busy = ref.watch(
      googleBusyProvider((
        start: start,
        end: due.isAfter(start) ? due : start.add(defaultBlockDuration),
        taskId: taskId,
        eventKey: draft.importedEvent?.key,
      )),
    );
    if (busy.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final first = busy.first;
    final title = first.title.isEmpty ? l10n.googleEventUntitled : first.title;
    final from = formatTime(first.start), to = formatTime(first.end);
    final tones = context.palette.warning;
    return Container(
      margin: EdgeInsets.only(top: context.space.sm),
      padding: EdgeInsets.symmetric(
        horizontal: context.space.md,
        vertical: context.space.sm,
      ),
      decoration: BoxDecoration(
        color: tones.tint,
        borderRadius: context.radius.mdAll,
      ),
      child: Row(
        children: [
          Icon(
            AppIcons.conflict,
            size: AppIconSize.standard,
            color: tones.onTint,
          ),
          SizedBox(width: context.space.sm),
          Expanded(
            child: Text(
              busy.length == 1
                  ? l10n.googleBusy(title, from, to)
                  : l10n.googleBusyMore(busy.length - 1, title, from, to),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyMedium!.copyWith(color: tones.onTint),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso dentro de Lembrar quando o aviso pode não tocar.
class _Banner extends StatelessWidget {
  const _Banner({
    required this.tones,
    required this.icon,
    required this.message,
    required this.action,
    required this.onAction,
  });

  final Tones tones;
  final IconData icon;
  final String message;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    return Container(
      margin: EdgeInsets.only(bottom: space.md),
      padding: EdgeInsets.all(space.md),
      decoration: BoxDecoration(
        color: tones.tint,
        borderRadius: context.radius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: AppIconSize.standard, color: tones.onTint),
              SizedBox(width: space.sm),
              Expanded(
                child: Text(
                  message,
                  style: context.text.bodyMedium!.copyWith(color: tones.onTint),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: onAction, child: Text(action)),
          ),
        ],
      ),
    );
  }
}

/// Tira o foco do campo de texto antes de abrir um seletor. Sem isso, ao
/// fechar o diálogo o Flutter devolve o foco ao título e o teclado sobe.
void _dropFocus() => FocusManager.instance.primaryFocus?.unfocus();
