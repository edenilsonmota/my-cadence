import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/clock.dart';
import '../../../app/l10n/l10n.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/dates.dart';
import '../../../data/db/database.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/form_controls.dart';
import '../../../shared/widgets/tab_scaffold.dart';
import '../../pomodoro/manual_time_sheet.dart';
import 'hub_providers.dart';
import 'hub_stats.dart';

/// Tempo de foco da tarefa (com as subtarefas), o previsto e os registros à
/// mão. Iniciar o foco fica na barra de baixo da tela.
class HubFocus extends ConsumerWidget {
  const HubFocus({required this.task, super.key});

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = ref.watch(clockProvider)();
    final sessions = ref.watch(taskSessionsProvider(task.id)).value ?? const [];
    final manual = [
      for (final s in sessions)
        if (s.manual && s.taskId == task.id) s,
    ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListPageTitle(l10n.navPomodoro),
        if (sessions.isNotEmpty || task.estimatedMinutes != null)
          _Total(
            summary: summarizeFocus(sessions, now),
            estimated: task.estimatedMinutes == null
                ? null
                : Duration(minutes: task.estimatedMinutes!),
          ),
        LinkRow(
          icon: AppIcons.time,
          label: l10n.manualTimeLog,
          onTap: () => showManualTimeSheet(
            context,
            taskId: task.id,
            // Já concluída: o tempo foi, em geral, no dia em que terminou.
            day: task.completedAt,
            at: task.hasTime ? task.startAt : null,
          ),
        ),
        if (manual.isNotEmpty) ...[
          ListPageTitle(l10n.manualTimeEntries),
          for (final s in manual.take(5))
            LinkRow(
              label: formatDuration(s.endedAt!.difference(s.startedAt)),
              detail: formatRelative(
                s.startedAt,
                now,
                withTime: true,
                lang: context.lang,
              ),
              trailing: IconButton(
                tooltip: l10n.manualTimeDelete,
                icon: const Icon(AppIcons.delete, size: AppIconSize.standard),
                onPressed: () =>
                    ref.read(pomodoroRepositoryProvider).deleteSession(s.id),
              ),
            ),
        ],
      ],
    );
  }
}

/// O total em destaque e, com previsão, quanto dela já foi.
class _Total extends StatelessWidget {
  const _Total({required this.summary, required this.estimated});

  final FocusSummary summary;
  final Duration? estimated;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final space = context.space;
    final muted = context.text.bodyMedium!.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    final sessions = summary.sessions;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: space.sm,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(formatDuration(summary.total), style: context.type.metric),
              if (estimated case final est?)
                Padding(
                  padding: EdgeInsets.only(bottom: space.xs),
                  child: Text(
                    l10n.hubFocusOf(formatDuration(est)),
                    style: muted,
                  ),
                ),
            ],
          ),
          if (estimated case final est? when est > Duration.zero) ...[
            SizedBox(height: space.sm),
            LinearProgressIndicator(
              value: (summary.total.inSeconds / est.inSeconds).clamp(0, 1),
              semanticsLabel: l10n.fieldEstimatedTime,
            ),
          ],
          if (sessions > 0) ...[
            SizedBox(height: space.sm),
            Text(
              l10n.hubFocusSessions(
                sessions,
                sessions == 1 ? l10n.unitSession : l10n.unitSessions,
              ),
              style: muted,
            ),
          ],
        ],
      ),
    );
  }
}
