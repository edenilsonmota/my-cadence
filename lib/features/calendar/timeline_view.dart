import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/calendar_layout.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import '../../data/providers.dart';
import '../google_calendar/domain/google_event.dart';
import '../google_calendar/google_calendar_providers.dart';
import '../google_calendar/presentation/google_event_views.dart';
import '../tasks/task_appearance.dart';
import '../tasks/task_providers.dart';
import 'calendar_entries.dart';
import 'calendar_providers.dart';

const _gutter = 48.0; // coluna das horas
const _minHourHeight = 24.0;
const _maxHourHeight = 160.0;
const _resizeZone = 16.0; // faixa no pé do bloco que redimensiona
const _pomodoroLane = 7.0; // faixa da camada de pomodoros

/// Altura de uma hora na linha do tempo (zoom), compartilhada por Dia e
/// Semana enquanto o app estiver aberto.
final hourHeightProvider = NotifierProvider<HourHeightNotifier, double>(
  HourHeightNotifier.new,
);

class HourHeightNotifier extends Notifier<double> {
  @override
  double build() => 56;

  void set(double v) => state = v.clamp(_minHourHeight, _maxHourHeight);
}

/// Visões Dia e Semana: cabeçalho dos dias, o que não tem horário (só na
/// Semana; no Dia é a lista acima) e a linha do tempo com os blocos.
class TimelineView extends ConsumerStatefulWidget {
  const TimelineView({
    required this.days,
    this.selected,
    this.onSelectDay,
    super.key,
  });

  /// Dias consecutivos mostrados (1 ou 7).
  final List<DateTime> days;

  /// Na Semana, o dia cuja lista aparece ao lado ou embaixo.
  final DateTime? selected;
  final ValueChanged<DateTime>? onSelectDay;

  @override
  ConsumerState<TimelineView> createState() => _TimelineViewState();
}

enum _DragMode { move, resize }

class _Drag {
  _Drag(this.entry, this.mode);

  final CalendarEntry entry;
  final _DragMode mode;
  Offset offset = Offset.zero;
}

class _TimelineViewState extends ConsumerState<TimelineView> {
  late final ScrollController _scroll;
  _Drag? _drag;

  // Pinça: ponteiros na tela e o estado no início do gesto.
  final _pointers = <int, Offset>{};
  double? _pinchStartDistance;
  double _pinchStartHeight = 0;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    final hour = ref.read(hourHeightProvider);
    // Começa perto de agora, com uma hora de folga acima.
    _scroll = ScrollController(
      initialScrollOffset: math.max(0, now.hour - 1) * hour,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  DateRange get _range =>
      (from: widget.days.first, to: addDays(widget.days.last, 1));

  // ─── Pinça ────────────────────────────────────────────────────────────────

  void _pointerDown(PointerDownEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2) {
      _pinchStartDistance = _distance();
      _pinchStartHeight = ref.read(hourHeightProvider);
      setState(() {}); // trava a rolagem durante a pinça
    }
  }

  void _pointerMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.position;
    final start = _pinchStartDistance;
    if (start == null || _pointers.length != 2 || start == 0) return;
    final old = ref.read(hourHeightProvider);
    ref
        .read(hourHeightProvider.notifier)
        .set(_pinchStartHeight * _distance() / start);
    final now = ref.read(hourHeightProvider);
    if (_scroll.hasClients && now != old) {
      // Mantém o mesmo horário no topo da tela.
      _scroll.jumpTo(
        (_scroll.offset * now / old).clamp(0, double.infinity).toDouble(),
      );
    }
  }

  void _pointerUp(PointerEvent e) {
    _pointers.remove(e.pointer);
    if (_pointers.length < 2 && _pinchStartDistance != null) {
      setState(() => _pinchStartDistance = null);
    }
  }

  double _distance() {
    final p = _pointers.values.toList();
    return (p[0] - p[1]).distance;
  }

  // ─── Arrastar ─────────────────────────────────────────────────────────────

  void _startDrag(CalendarEntry entry, _DragMode mode) {
    HapticFeedback.selectionClick();
    setState(() => _drag = _Drag(entry, mode));
  }

  void _updateDrag(Offset offset) => setState(() => _drag?.offset = offset);

  /// Onde o bloco arrastado vai parar (minutos em passos de 15).
  ({DateTime start, DateTime end}) _dropTarget(
    _Drag drag,
    double hourHeight,
    double dayWidth,
  ) {
    final minutes = roundToStep(drag.offset.dy / hourHeight * 60);
    final entry = drag.entry;
    if (drag.mode == _DragMode.resize) {
      var end = entry.end.add(Duration(minutes: minutes));
      final min = entry.start.add(minBlockDuration);
      if (end.isBefore(min)) end = min;
      return (start: entry.start, end: end);
    }
    final dayShift = widget.days.length == 1
        ? 0
        : (drag.offset.dx / dayWidth).round();
    final start = addDays(
      entry.start,
      dayShift,
    ).add(Duration(minutes: minutes));
    return (start: start, end: start.add(entry.end.difference(entry.start)));
  }

  Future<void> _endDrag(double hourHeight, double dayWidth) async {
    final drag = _drag;
    if (drag == null) return;
    final target = _dropTarget(drag, hourHeight, dayWidth);
    setState(() => _drag = null);
    final entry = drag.entry;
    if (target.start == entry.start && target.end == entry.end) return;
    final times = drag.mode == _DragMode.move
        ? moveEntry(entry, target.start)
        : resizeEntry(entry, target.end);
    await ref
        .read(tasksRepositoryProvider)
        .rescheduleTask(
          entry.task.id,
          startAt: times.startAt,
          dueAt: times.dueAt,
          moveSeries: true,
        );
    if (!mounted || !entry.isRoutine) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.agendaRoutineRescheduled)),
      );
  }

  // ─── Construção ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(calendarEntriesProvider(_range));
    final settings =
        ref.watch(calendarSettingsProvider).value ?? const CalendarSettings();
    final sessions = settings.showPomodoros
        ? ref.watch(focusSessionsProvider(_range)).value ?? const []
        : const <PomodoroSession>[];
    final resolver = ref.watch(appearanceResolverProvider);
    final hourHeight = ref.watch(hourHeightProvider);
    final today = ref.watch(todayProvider);
    final list = entries.value ?? const <CalendarEntry>[];
    final google = ref.watch(googleEventsProvider(_range));

    return Column(
      children: [
        // Um dia só: a faixa da semana, acima, já mostra qual é.
        if (widget.days.length > 1) ...[
          _DaysHeader(
            days: widget.days,
            today: today,
            selected: widget.selected,
            onSelect: widget.onSelectDay,
          ),
          _UntimedStrip(
            days: widget.days,
            entries: list,
            events: google,
            resolver: resolver,
            onSelect: widget.onSelectDay,
          ),
        ],
        const Divider(height: 1),
        Expanded(
          child: Listener(
            onPointerDown: _pointerDown,
            onPointerMove: _pointerMove,
            onPointerUp: _pointerUp,
            onPointerCancel: _pointerUp,
            child: SingleChildScrollView(
              controller: _scroll,
              physics: _pinchStartDistance != null || _drag != null
                  ? const NeverScrollableScrollPhysics()
                  : null,
              // Folga no fim para o aviso de próxima tarefa e o botão +.
              padding: EdgeInsets.only(
                bottom: 80 + MediaQuery.paddingOf(context).bottom,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 24 * hourHeight,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final dayWidth =
                        (box.maxWidth - _gutter) / widget.days.length;
                    return _buildGrid(
                      context,
                      list,
                      google,
                      sessions,
                      resolver,
                      hourHeight,
                      dayWidth,
                      settings.showPomodoros,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGrid(
    BuildContext context,
    List<CalendarEntry> entries,
    List<GoogleEvent> google,
    List<PomodoroSession> sessions,
    AppearanceResolver resolver,
    double hourHeight,
    double dayWidth,
    bool pomodoroLayer,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final lane = pomodoroLayer ? _pomodoroLane + 2 : 0.0;
    final children = <Widget>[];
    final drag = _drag;

    for (final (i, day) in widget.days.indexed) {
      final timed = entriesOfDay(entries, day).timed;
      final dayEnd = addDays(day, 1);
      final events = [
        for (final e in google)
          if (!e.allDay && e.occursOn(day)) e,
      ];
      // Tarefas e eventos do Google dividem as mesmas colunas.
      final spans = [
        for (final e in [
          for (final t in timed) (start: t.start, end: t.end),
          for (final g in events) (start: g.start, end: g.end),
        ])
          (
            start: e.start.isBefore(day) ? day : e.start,
            end: e.end.isAfter(dayEnd) ? dayEnd : e.end,
          ),
      ];
      final slots = layoutOverlaps(spans);
      final usable = dayWidth - lane - 2;
      ({double left, double top, double width, double height}) place(int j) {
        final top = minutesFrom(day, spans[j].start) * hourHeight / 60;
        final width = usable / slots[j].columns;
        return (
          left: _gutter + i * dayWidth + slots[j].column * width + 1,
          top: top,
          width: width - 2,
          height:
              math.max(
                minutesFrom(day, spans[j].end) * hourHeight / 60 - top,
                hourHeight / 4,
              ) -
              1,
        );
      }

      for (final (j, e) in events.indexed) {
        final at = place(timed.length + j);
        children.add(
          Positioned(
            key: ValueKey('google-${e.id}-${day.day}'),
            left: at.left,
            top: at.top,
            width: at.width,
            height: at.height,
            child: GoogleEventBlock(event: e),
          ),
        );
      }
      for (final (j, e) in timed.indexed) {
        final at = place(j);
        final dragging =
            drag?.entry.key == e.key && drag?.entry.start == e.start;
        children.add(
          Positioned(
            key: ValueKey('bloco-${e.key}-${day.day}'),
            left: at.left,
            top: at.top,
            width: at.width,
            height: at.height,
            child: Opacity(
              opacity: dragging ? 0.35 : 1,
              child: _Block(
                entry: e,
                tones: e.missed
                    ? context.palette.danger
                    : entryTones(context, e.task, resolver),
                icon: e.missed ? AppIcons.close : entryIcon(e.task, resolver),
                hourHeight: hourHeight,
                onTap: () => openCalendarEntry(context, ref, e),
                onDragStart: e.movable ? (mode) => _startDrag(e, mode) : null,
                onDragUpdate: _updateDrag,
                onDragEnd: () => _endDrag(hourHeight, dayWidth),
              ),
            ),
          ),
        );
      }

      if (pomodoroLayer) {
        final now = ref.read(clockProvider)();
        for (final s in sessions) {
          final end = s.endedAt ?? now;
          if (!s.startedAt.isBefore(dayEnd) || !end.isAfter(day)) continue;
          final from = s.startedAt.isBefore(day) ? day : s.startedAt;
          final to = end.isAfter(dayEnd) ? dayEnd : end;
          final top = minutesFrom(day, from) * hourHeight / 60;
          children.add(
            Positioned(
              left: _gutter + (i + 1) * dayWidth - _pomodoroLane - 1,
              top: top,
              width: _pomodoroLane,
              height: math.max(minutesFrom(day, to) * hourHeight / 60 - top, 3),
              child: Tooltip(
                message: context.l10n.timelineFocus(
                  '${formatTime(s.startedAt)}–${formatTime(to)}',
                ),
                child: CustomPaint(painter: _HatchPainter(scheme.tertiary)),
              ),
            ),
          );
        }
      }
    }

    // Prévia do bloco arrastado.
    if (drag != null) {
      final target = _dropTarget(drag, hourHeight, dayWidth);
      final dayIndex = widget.days.indexWhere(
        (d) => isSameDay(d, target.start),
      );
      if (dayIndex >= 0) {
        final day = widget.days[dayIndex];
        final top = minutesFrom(day, target.start) * hourHeight / 60;
        final bottom = minutesFrom(day, target.end) * hourHeight / 60;
        children.add(
          Positioned(
            left: _gutter + dayIndex * dayWidth + 1,
            top: top,
            width: dayWidth - lane - 3,
            height: math.max(bottom - top, hourHeight / 4),
            child: IgnorePointer(
              child: _Block(
                entry: drag.entry,
                tones: entryTones(context, drag.entry.task, resolver),
                icon: entryIcon(drag.entry.task, resolver),
                hourHeight: hourHeight,
                timeOverride: target,
                elevated: true,
              ),
            ),
          ),
        );
      }
    }

    return Stack(
      children: [
        // Fundo: grade de horas; toque longo cria tarefa naquele horário.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPressStart: (d) {
              final i = ((d.localPosition.dx - _gutter) / dayWidth).floor();
              if (i < 0 || i >= widget.days.length) return;
              final minutes = floorToStep(
                (d.localPosition.dy / hourHeight * 60).floor(),
              ).clamp(0, 24 * 60 - 15);
              HapticFeedback.selectionClick();
              context.push(
                Routes.newTask(
                  at: widget.days[i].add(Duration(minutes: minutes)),
                ),
              );
            },
            child: CustomPaint(
              painter: _GridPainter(
                hourHeight: hourHeight,
                days: widget.days.length,
                lineColor: scheme.outlineVariant.withValues(alpha: 0.6),
                labelStyle: Theme.of(context).textTheme.labelSmall!
                    .copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
        ),
        ...children,
        _NowLine(days: widget.days, hourHeight: hourHeight, dayWidth: dayWidth),
      ],
    );
  }
}

/// Abaixo desta largura (os sete dias no celular) o bloco mostra só a cor e a
/// hora: o nome não caberia, e está na lista do dia.
const narrowBlock = 56.0;

/// A hora de início num bloco estreito; recortada se nem ela couber.
class NarrowBlockTime extends StatelessWidget {
  const NarrowBlockTime({required this.time, required this.color, super.key});

  final DateTime time;
  final Color color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => box.maxWidth < 30
        ? const SizedBox.expand()
        : OverflowBox(
            alignment: Alignment.topLeft,
            minHeight: 0,
            maxHeight: double.infinity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(3, 2, 0, 0),
              child: Text(
                formatTime(time),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: context.type.micro.tabular.copyWith(color: color),
              ),
            ),
          ),
  );
}

/// Bloco de uma tarefa, cheio na cor dela; feita ou perdida fica apagado.
class _Block extends StatelessWidget {
  const _Block({
    required this.entry,
    required this.tones,
    required this.icon,
    required this.hourHeight,
    this.onTap,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
    this.timeOverride,
    this.elevated = false,
  });

  final CalendarEntry entry;
  final Tones tones;
  final IconData icon;
  final double hourHeight;
  final VoidCallback? onTap;
  final void Function(_DragMode mode)? onDragStart;
  final ValueChanged<Offset>? onDragUpdate;
  final VoidCallback? onDragEnd;
  final ({DateTime start, DateTime end})? timeOverride;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done = entry.done;
    final text = done
        ? colors.onSurfaceVariant
        : entry.missed
        ? tones.onTint
        : colors.surface;
    final fill = done
        ? colors.surfaceContainerHigh
        : entry.missed
        ? tones.tint
        : tones.strong;
    final start = timeOverride?.start ?? entry.start;
    final end = timeOverride?.end ?? entry.end;
    final titleStyle = context.text.labelLarge!.copyWith(
      color: text,
      fontWeight: FontWeight.w600,
      decoration: done ? TextDecoration.lineThrough : null,
      decorationColor: text,
    );

    final block = LayoutBuilder(
      builder: (context, box) {
        final roomy = box.maxHeight >= 34;
        if (box.maxWidth < narrowBlock) {
          return Material(
            color: fill,
            elevation: elevated ? 4 : 0,
            borderRadius: context.radius.xsAll,
            clipBehavior: Clip.antiAlias,
            child: NarrowBlockTime(time: start, color: text),
          );
        }
        return Material(
          color: fill,
          elevation: elevated ? 4 : 0,
          borderRadius: context.radius.smAll,
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              box.maxWidth >= 120 ? 10 : 5,
              roomy ? 5 : 1,
              2,
              0,
            ),
            // Bloco curto (15 min) é mais baixo que uma linha de texto: o
            // conteúdo pode passar da altura e é recortado pelo Material.
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Ícone da tarefa quando cabe; rotina mostra o de repetir.
                      if (entry.missed ||
                          entry.isRoutine && box.maxWidth >= 56 ||
                          box.maxWidth >= 160)
                        Padding(
                          padding: const EdgeInsets.only(right: 3),
                          child: Icon(
                            entry.missed
                                ? AppIcons.close
                                : entry.isRoutine
                                ? AppIcons.repeat
                                : icon,
                            size: 12,
                            color: text,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          entry.task.title,
                          maxLines: roomy ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: titleStyle,
                        ),
                      ),
                    ],
                  ),
                  if (roomy)
                    // Coluna estreita: só o início, para não passar por cima
                    // da alça.
                    Text(
                      box.maxWidth >= 120
                          ? '${formatTime(start)}–${formatTime(end)}'
                          : formatTime(start),
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: Theme.of(context).textTheme.labelSmall!
                          .copyWith(color: text.withValues(alpha: 0.85)),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );

    final content = Semantics(
      button: true,
      label:
          '${entry.task.title}, ${formatTime(start)} a ${formatTime(end)}'
          '${done
              ? ', concluída'
              : entry.missed
              ? ', não concluída'
              : ''}',
      excludeSemantics: true,
      child: block,
    );
    if (onTap == null) return content;

    return LayoutBuilder(
      builder: (context, box) => GestureDetector(
        onTap: onTap,
        onLongPressStart: onDragStart == null
            ? null
            : (d) => onDragStart!(
                box.maxHeight >= 2 * _resizeZone &&
                        d.localPosition.dy > box.maxHeight - _resizeZone
                    ? _DragMode.resize
                    : _DragMode.move,
              ),
        onLongPressMoveUpdate: onDragStart == null
            ? null
            : (d) => onDragUpdate?.call(d.offsetFromOrigin),
        onLongPressEnd: onDragStart == null ? null : (_) => onDragEnd?.call(),
        onLongPressCancel: onDragStart == null ? null : onDragEnd,
        child: Stack(
          fit: StackFit.expand,
          children: [
            content,
            // Alça visual do redimensionamento.
            if (onDragStart != null &&
                box.maxHeight >= 2 * _resizeZone &&
                box.maxWidth >= narrowBlock)
              Align(
                alignment: box.maxWidth >= 120
                    ? Alignment.bottomCenter
                    : Alignment.bottomRight,
                child: Container(
                  width: 16,
                  height: 3,
                  margin: const EdgeInsets.fromLTRB(0, 0, 5, 4),
                  decoration: BoxDecoration(
                    color: text.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cabeçalho com dia da semana e número: o escolhido cheio, hoje na cor de
/// destaque.
class _DaysHeader extends StatelessWidget {
  const _DaysHeader({
    required this.days,
    required this.today,
    this.selected,
    this.onSelect,
  });

  final List<DateTime> days;
  final DateTime today;
  final DateTime? selected;
  final ValueChanged<DateTime>? onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final weekdays = weekdaysShortFor(context.lang);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Row(
        children: [
          const SizedBox(width: _gutter),
          for (final day in days)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onSelect == null ? null : () => onSelect!(day),
                child: Column(
                  children: [
                    Text(
                      weekdays[day.weekday - 1],
                      style: theme.textTheme.labelSmall!.copyWith(
                        color: isSameDay(day, today)
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: selected != null && isSameDay(day, selected!)
                          ? BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                            )
                          : null,
                      child: Text(
                        '${day.day}',
                        style: theme.textTheme.titleSmall!.copyWith(
                          color: selected != null && isSameDay(day, selected!)
                              ? scheme.onPrimary
                              : isSameDay(day, today)
                              ? scheme.primary
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// O que não tem horário em cada dia da semana. Com espaço, os nomes (até
/// [_names]); no celular, só quantos são. Tocar escolhe o dia, e a lista dele
/// mostra todos.
class _UntimedStrip extends StatelessWidget {
  const _UntimedStrip({
    required this.days,
    required this.entries,
    required this.events,
    required this.resolver,
    this.onSelect,
  });

  static const _names = 3;

  final List<DateTime> days;
  final List<CalendarEntry> entries;
  final List<GoogleEvent> events;
  final AppearanceResolver resolver;
  final ValueChanged<DateTime>? onSelect;

  @override
  Widget build(BuildContext context) {
    Iterable<Widget> chips(DateTime day, {required bool routines}) => [
      for (final e in entriesOfDay(entries, day).allDay)
        if (e.isRoutine == routines)
          EntryChip(entry: e, tones: entryTones(context, e.task, resolver)),
    ];
    final perDay = <List<Widget>>[
      for (final d in days)
        [
          // O que é só daquele dia antes das rotinas.
          ...chips(d, routines: false),
          for (final e in events)
            if (e.allDay && e.occursOn(d)) GoogleEventChip(event: e),
          ...chips(d, routines: true),
        ],
    ];
    if (perDay.every((l) => l.isEmpty)) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, box) {
        final named = (box.maxWidth - _gutter) / days.length >= narrowBlock;
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: _gutter,
                child: Text(
                  context.l10n.agendaAllDayShort,
                  textAlign: TextAlign.center,
                  style: context.type.micro,
                ),
              ),
              for (final (i, list) in perDay.indexed)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: list.isEmpty
                        ? null
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (named) ...list.take(_names),
                              if (!named || list.length > _names)
                                _count(
                                  context,
                                  days[i],
                                  list.length,
                                  named
                                      ? '+${list.length - _names}'
                                      : '${list.length}',
                                ),
                            ],
                          ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _count(BuildContext context, DateTime day, int total, String text) =>
      Semantics(
        button: true,
        label: context.l10n.agendaUntimedCount(total),
        excludeSemantics: true,
        child: Material(
          color: context.colors.surfaceContainerHigh,
          borderRadius: context.radius.xsAll,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onSelect == null ? null : () => onSelect!(day),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: context.space.xs),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: context.text.labelSmall!.tabular,
              ),
            ),
          ),
        ),
      );
}

/// Abre a tarefa; numa ocorrência perdida, pergunta se foi feita.
Future<void> openCalendarEntry(
  BuildContext context,
  WidgetRef ref,
  CalendarEntry entry,
) async {
  if (!entry.missed || entry.completionId == null) {
    await context.push(Routes.task(entry.task.id));
    return;
  }
  final repo = ref.read(tasksRepositoryProvider);
  final l10n = context.l10n;
  final action = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.routineMissedDialogTitle),
      content: Text(l10n.routineMissedDialogBody(entry.task.title)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop('open'),
          child: Text(l10n.routineOpenTask),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop('done'),
          child: Text(l10n.routineMarkAsDone),
        ),
      ],
    ),
  );
  if (action == 'done') {
    await repo.setCompletionStatus(
      entry.completionId!,
      OccurrenceStatus.concluida,
    );
  } else if (action == 'open' && context.mounted) {
    await context.push(Routes.task(entry.task.id));
  }
}

/// Item compacto (dia inteiro e visão Mês). [dense] usa altura fixa de
/// [EntryChip.denseHeight] (grade do mês).
class EntryChip extends ConsumerWidget {
  const EntryChip({
    required this.entry,
    required this.tones,
    this.dense = false,
    super.key,
  });

  static const denseHeight = 16.0;

  final CalendarEntry entry;
  final Tones tones;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effective = entry.missed ? context.palette.danger : tones;
    final colors = context.colors;
    final text = entry.done
        ? colors.onSurfaceVariant
        : entry.missed
        ? effective.onTint
        : colors.surface;
    final base = dense ? context.type.micro : context.text.labelSmall!;
    final chip = Material(
      color: entry.done
          ? colors.surfaceContainerHigh
          : entry.missed
          ? effective.tint
          : effective.strong,
      borderRadius: context.radius.xsAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: dense ? null : () => openCalendarEntry(context, ref, entry),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: dense ? 3 : 6,
            vertical: dense ? 0 : 3,
          ),
          child: Row(
            children: [
              if (entry.missed)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Icon(
                    AppIcons.close,
                    size: dense ? 9 : 11,
                    color: text,
                  ),
                ),
              Expanded(
                child: Text(
                  entry.task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: base.copyWith(
                    color: text,
                    fontWeight: FontWeight.w600,
                    decoration: entry.done ? TextDecoration.lineThrough : null,
                    decorationColor: text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: dense ? SizedBox(height: denseHeight - 2, child: chip) : chip,
    );
  }
}

/// Linha da hora atual, redesenhada a cada minuto.
class _NowLine extends ConsumerWidget {
  const _NowLine({
    required this.days,
    required this.hourHeight,
    required this.dayWidth,
  });

  final List<DateTime> days;
  final double hourHeight;
  final double dayWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(tickerProvider.select((t) => t.value?.minute));
    final now = ref.watch(clockProvider)();
    final i = days.indexWhere((d) => isSameDay(d, now));
    // Sempre posicionado: um filho solto faria o Stack medir 0 de largura.
    if (i < 0) return const Positioned(left: 0, top: 0, child: SizedBox());
    final color = context.palette.late.strong;
    final top = minutesFrom(days[i], now) * hourHeight / 60;
    return Positioned(
      left: 0,
      right: 0,
      top: top - 10,
      height: 20,
      child: IgnorePointer(
        child: Row(
          children: [
            // A hora de agora, por cima da coluna das horas.
            Container(
              width: _gutter - 4,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                borderRadius: context.radius.smAll,
              ),
              child: Text(
                formatTime(now),
                style: context.text.labelMedium!.tabular.copyWith(
                  color: context.colors.surface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(width: 4 + i * dayWidth),
            SizedBox(
              width: dayWidth,
              height: 2,
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.hourHeight,
    required this.days,
    required this.lineColor,
    required this.labelStyle,
  });

  final double hourHeight;
  final int days;
  final Color lineColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    final dayWidth = (size.width - _gutter) / days;
    for (var h = 0; h < 24; h++) {
      final y = h * hourHeight;
      canvas.drawLine(Offset(_gutter, y), Offset(size.width, y), line);
      if (h == 0) continue;
      final label = TextPainter(
        text: TextSpan(text: '${two(h)}:00', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(_gutter - label.width - 6, y - label.height / 2),
      );
    }
    for (var i = 0; i <= days; i++) {
      final x = _gutter + i * dayWidth;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.hourHeight != hourHeight ||
      old.days != days ||
      old.lineColor != lineColor ||
      old.labelStyle != labelStyle;
}

/// Hachura diagonal das sessões de foco.
class _HatchPainter extends CustomPainter {
  _HatchPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = color.withValues(alpha: 0.15));
    canvas.save();
    canvas.clipRect(rect);
    final stroke = Paint()
      ..color = color.withValues(alpha: 0.8)
      ..strokeWidth = 1.5;
    for (var y = -size.width; y < size.height; y += 5) {
      canvas.drawLine(Offset(0, y + size.width), Offset(size.width, y), stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HatchPainter old) => old.color != color;
}
