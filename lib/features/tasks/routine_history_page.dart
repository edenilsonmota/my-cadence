import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';
import '../../data/providers.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/skeleton.dart';
import 'routine_history_logic.dart';
import 'task_providers.dart';

/// Histórico completo de uma rotina, com resumo de concluídas/não concluídas,
/// busca por dia, filtro por status/data e alternância direta de qualquer dia.
class RoutineHistoryPage extends ConsumerStatefulWidget {
  const RoutineHistoryPage({required this.taskId, super.key});

  final String taskId;

  @override
  ConsumerState<RoutineHistoryPage> createState() => _RoutineHistoryPageState();
}

class _RoutineHistoryPageState extends ConsumerState<RoutineHistoryPage> {
  final _query = TextEditingController();
  RoutineHistoryFilter _filter = RoutineHistoryFilter.all;
  DateTime? _pickedDay;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BuildContext context, DateTime today) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: _pickedDay ?? today,
      firstDate: DateTime(2020),
      lastDate: addDays(today, 365),
    );
    if (picked != null && mounted) {
      setState(() => _pickedDay = startOfDay(picked));
    }
  }

  Future<void> _toggleStatus(TaskCompletion completion) {
    final next = completion.status == OccurrenceStatus.concluida
        ? OccurrenceStatus.naoConcluida
        : OccurrenceStatus.concluida;
    return ref
        .read(tasksRepositoryProvider)
        .setCompletionStatus(completion.id, next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.lang;
    final space = context.space;
    final palette = context.palette;
    final colors = context.colors;
    final today = ref.watch(todayProvider);
    final task = ref.watch(taskProvider(widget.taskId)).value;
    final completionsAsync = ref.watch(completionsProvider(widget.taskId));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.routineHistory),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.date),
            tooltip: l10n.routineHistoryPickDate,
            onPressed: () => _pickDate(context, today),
          ),
        ],
      ),
      body: completionsAsync.when(
        loading: () => const SkeletonList(),
        error: (_, _) =>
            EmptyState(icon: AppIcons.error, message: l10n.taskLoadOneError),
        data: (completions) {
          final summary = summarizeRoutineHistory(completions);
          final filtered = filterRoutineHistory(
            completions,
            filter: _filter,
            query: _query.text,
            pickedDay: _pickedDay,
            today: today,
            lang: lang,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  space.page,
                  space.sm,
                  space.page,
                  space.sm,
                ),
                child: Container(
                  padding: EdgeInsets.all(space.md),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: context.radius.mdAll,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (task != null) ...[
                        Text(
                          task.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleSmall,
                        ),
                        SizedBox(height: space.sm),
                      ],
                      Wrap(
                        spacing: space.sm,
                        runSpacing: space.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _CountBadge(
                            icon: AppIcons.check,
                            label: l10n.routineDoneCount(summary.done),
                            tones: palette.success,
                          ),
                          _CountBadge(
                            icon: AppIcons.close,
                            label: l10n.routineMissedCount(summary.missed),
                            tones: palette.danger,
                          ),
                          if (summary.total > 0)
                            Text(
                              '${summary.ratePercent}%',
                              style: context.text.labelLarge?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: space.page),
                child: TextField(
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(AppIcons.search),
                    hintText: l10n.routineHistorySearchHint,
                    suffixIcon: _query.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(AppIcons.close),
                            tooltip: l10n.actionClear,
                            onPressed: () {
                              _query.clear();
                              setState(() {});
                            },
                          ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              SizedBox(height: space.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: space.page),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(l10n.routineHistoryFilterAll(summary.total)),
                      selected: _filter == RoutineHistoryFilter.all,
                      onSelected: (_) =>
                          setState(() => _filter = RoutineHistoryFilter.all),
                    ),
                    SizedBox(width: space.sm),
                    ChoiceChip(
                      label: Text(l10n.routineHistoryFilterDone(summary.done)),
                      selected: _filter == RoutineHistoryFilter.done,
                      onSelected: (_) =>
                          setState(() => _filter = RoutineHistoryFilter.done),
                    ),
                    SizedBox(width: space.sm),
                    ChoiceChip(
                      label: Text(
                        l10n.routineHistoryFilterMissed(summary.missed),
                      ),
                      selected: _filter == RoutineHistoryFilter.missed,
                      onSelected: (_) =>
                          setState(() => _filter = RoutineHistoryFilter.missed),
                    ),
                    if (_pickedDay case final day?) ...[
                      SizedBox(width: space.sm),
                      InputChip(
                        avatar: const Icon(
                          AppIcons.date,
                          size: AppIconSize.meta,
                        ),
                        label: Text(formatDate(day, today, lang: lang)),
                        onDeleted: () => setState(() => _pickedDay = null),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: space.xs),
              Expanded(
                child: completions.isEmpty
                    ? EmptyState(
                        icon: AppIcons.history,
                        message: l10n.routineHistoryEmpty,
                      )
                    : filtered.isEmpty
                    ? EmptyState(
                        icon: AppIcons.searchEmpty,
                        message: l10n.routineHistoryNoMatches,
                      )
                    : ListView.builder(
                        padding: EdgeInsets.only(bottom: space.xl),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return _HistoryRow(
                            completion: item,
                            today: today,
                            lang: lang,
                            onToggle: () => _toggleStatus(item),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.completion,
    required this.today,
    required this.lang,
    required this.onToggle,
  });

  final TaskCompletion completion;
  final DateTime today;
  final String lang;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final done = completion.status == OccurrenceStatus.concluida;
    final tones = done ? palette.success : palette.danger;
    final occ = completion.occurrence;
    final formatted = _capitalize(formatDate(occ, today, lang: lang));
    final relative = formatRelative(occ, today, lang: lang);
    final dayLabel = relative.toLowerCase() == formatted.toLowerCase()
        ? formatted
        : '$relative · $formatted';
    final actionHint = done ? l10n.routineMarkAsMissed : l10n.routineMarkAsDone;

    return ListTile(
      onTap: onToggle,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tones.tint,
          borderRadius: context.radius.pillAll,
        ),
        child: Icon(
          done ? AppIcons.check : AppIcons.close,
          size: AppIconSize.standard,
          color: tones.strong,
        ),
      ),
      title: Text(dayLabel),
      subtitle: Text(
        done ? l10n.routineStatusDone : l10n.routineStatusMissed,
        style: context.text.bodySmall?.copyWith(color: tones.strong),
      ),
      trailing: Tooltip(
        message: actionHint,
        child: Switch(value: done, onChanged: (_) => onToggle()),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({
    required this.icon,
    required this.label,
    required this.tones,
  });

  final IconData icon;
  final String label;
  final Tones tones;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: space.sm, vertical: space.xs),
      decoration: BoxDecoration(
        color: tones.tint,
        borderRadius: context.radius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppIconSize.meta, color: tones.strong),
          SizedBox(width: space.xs),
          Text(
            label,
            style: context.text.labelMedium?.copyWith(color: tones.onTint),
          ),
        ],
      ),
    );
  }
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
