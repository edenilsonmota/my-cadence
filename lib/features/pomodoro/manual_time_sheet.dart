import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../data/providers.dart';
import '../../shared/widgets/form_controls.dart';
import '../tasks/hub/hub_stats.dart' show formatDuration;

/// Durações prontas (minutos) para registrar com um toque.
const manualTimePresets = [15, 30, 60, 120];

/// Início sugerido: hoje, terminando agora; em outro dia, às 9h.
DateTime suggestedManualStart({
  required DateTime day,
  required Duration duration,
  required DateTime now,
}) => isSameDay(day, now)
    ? now.subtract(duration)
    : DateTime(day.year, day.month, day.day, 9);

/// Folha para registrar à mão um tempo de foco já feito na tarefa [taskId].
Future<void> showManualTimeSheet(BuildContext context, {String? taskId}) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ManualTimeSheet(taskId: taskId),
    );

class _ManualTimeSheet extends ConsumerStatefulWidget {
  const _ManualTimeSheet({required this.taskId});

  final String? taskId;

  @override
  ConsumerState<_ManualTimeSheet> createState() => _ManualTimeSheetState();
}

class _ManualTimeSheetState extends ConsumerState<_ManualTimeSheet> {
  int _hours = 0;
  int _minutes = 30;
  late DateTime _day = startOfDay(ref.read(clockProvider)());

  /// `null` = início sugerido ([suggestedManualStart]).
  TimeOfDay? _start;
  bool _saving = false;

  Duration get _duration => Duration(hours: _hours, minutes: _minutes);

  DateTime get _startAt {
    if (_start case final t?) {
      return DateTime(_day.year, _day.month, _day.day, t.hour, t.minute);
    }
    return suggestedManualStart(
      day: _day,
      duration: _duration,
      now: ref.read(clockProvider)(),
    );
  }

  Future<void> _pickDay() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) setState(() => _day = startOfDay(picked));
  }

  Future<void> _pickStart() async {
    final current = _startAt;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _save() async {
    if (_duration == Duration.zero || _saving) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    await ref
        .read(pomodoroRepositoryProvider)
        .logManualFocus(
          taskId: widget.taskId,
          startedAt: _startAt,
          duration: _duration,
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.manualTimeSaved(formatDuration(_duration))),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.lang;
    final space = context.space;
    final now = ref.watch(clockProvider)();
    final total = _hours * 60 + _minutes;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          space.page,
          0,
          space.page,
          space.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.manualTimeTitle, style: context.text.headlineSmall),
            SizedBox(height: space.xs),
            Text(
              l10n.manualTimeHint,
              style: context.text.bodyMedium!.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            SizedBox(height: space.lg),
            SegmentRow<int>(
              options: [
                for (final m in manualTimePresets)
                  (m, formatDuration(Duration(minutes: m))),
              ],
              selected: total,
              onSelected: (m) => setState(() {
                _hours = m ~/ 60;
                _minutes = m % 60;
              }),
            ),
            SizedBox(height: space.sm),
            StepperRow.number(
              label: l10n.manualTimeHours,
              value: _hours,
              min: 0,
              max: 23,
              format: (v) => '$v',
              onChanged: (v) => setState(() => _hours = v),
            ),
            StepperRow.number(
              label: l10n.manualTimeMinutes,
              value: _minutes,
              min: 0,
              max: 59,
              step: 5,
              format: (v) => '$v',
              onChanged: (v) => setState(() => _minutes = v),
            ),
            FieldValueRow(
              icon: AppIcons.date,
              label: l10n.manualTimeDay,
              value: formatRelative(_day, now, lang: lang),
              active: true,
              onTap: _pickDay,
            ),
            FieldValueRow(
              icon: AppIcons.time,
              label: l10n.manualTimeStart,
              value: formatTime(_startAt),
              active: true,
              onTap: _pickStart,
            ),
            SizedBox(height: space.lg),
            FilledButton(
              onPressed: total == 0 || _saving ? null : _save,
              child: Text(l10n.manualTimeLog),
            ),
          ],
        ),
      ),
    );
  }
}
