import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/clock.dart';
import '../../../app/l10n/l10n.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/dates.dart';
import '../../../data/db/database.dart';
import '../../../data/providers.dart';
import '../../../shared/widgets/section_header.dart';
import '../../pomodoro/manual_time_sheet.dart';
import 'hub_providers.dart';
import 'hub_stats.dart';

enum HubToolsPart { shortcuts, sections }

/// Pomodoro no hub da tarefa: vira atalho no topo enquanto não há foco nem
/// estimativa, e seção depois disso.
class HubTools extends ConsumerWidget {
  const HubTools({required this.task, required this.part, super.key});

  final Task task;
  final HubToolsPart part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = ref.watch(clockProvider)();
    final sessions = ref.watch(taskSessionsProvider(task.id)).value ?? const [];
    final hasPomodoro = sessions.isNotEmpty || task.estimatedMinutes != null;
    if (hasPomodoro != (part == HubToolsPart.sections)) {
      return const SizedBox.shrink();
    }

    void startFocus() => context.push(Routes.pomodoro(taskId: task.id));
    void logTime() => showManualTimeSheet(context, taskId: task.id);

    if (part == HubToolsPart.shortcuts) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          context.space.page,
          0,
          context.space.page,
          context.space.sm,
        ),
        child: Wrap(
          spacing: context.space.sm,
          runSpacing: context.space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.hubAdd, style: context.type.section),
            ActionChip(
              avatar: const Icon(AppIcons.pomodoro),
              label: Text(l10n.navPomodoro),
              onPressed: startFocus,
            ),
            ActionChip(
              avatar: const Icon(AppIcons.time),
              label: Text(l10n.manualTimeLog),
              onPressed: logTime,
            ),
          ],
        ),
      );
    }

    return _PomodoroSection(
      summary: summarizeFocus(sessions, now),
      estimated: task.estimatedMinutes == null
          ? null
          : Duration(minutes: task.estimatedMinutes!),
      manual: [
        for (final s in sessions)
          if (s.manual && s.taskId == task.id) s,
      ]..sort((a, b) => b.startedAt.compareTo(a.startedAt)),
      onStart: startFocus,
      onLogTime: logTime,
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;

  /// Mantido para quem chama; a seção usa só o rótulo (menos ruído).
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [SectionHeader(title), ...children],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.space.page,
        context.space.xs,
        context.space.page,
        0,
      ),
      child: Wrap(
        spacing: context.space.sm,
        runSpacing: context.space.xs,
        children: children,
      ),
    );
  }
}

class _PomodoroSection extends ConsumerWidget {
  const _PomodoroSection({
    required this.summary,
    required this.estimated,
    required this.manual,
    required this.onStart,
    required this.onLogTime,
  });

  final FocusSummary summary;

  /// Tempo estimado (comparado com todo o foco, inclusive o manual).
  final Duration? estimated;

  /// Registros manuais da própria tarefa, do mais recente ao mais antigo.
  final List<PomodoroSession> manual;
  final VoidCallback onStart;
  final VoidCallback onLogTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lang = context.lang;
    final now = ref.watch(clockProvider)();
    final sessions = summary.sessions;
    return _Section(
      title: l10n.navPomodoro,
      icon: AppIcons.pomodoro,
      children: [
        ListTile(
          title: Text(l10n.hubFocusTimeValue(formatDuration(summary.total))),
          subtitle: Text(
            sessions == 0
                ? l10n.hubNoSessionsYet
                : l10n.hubFocusSessions(
                    sessions,
                    sessions == 1 ? l10n.unitSession : l10n.unitSessions,
                  ),
          ),
        ),
        if (estimated case final est?)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.hubEstimatedTime(
                    formatDuration(summary.total),
                    formatDuration(est),
                  ),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: est == Duration.zero
                      ? 0
                      : (summary.total.inSeconds / est.inSeconds).clamp(0, 1),
                  semanticsLabel: l10n.agendaCompletedPomodoros,
                ),
              ],
            ),
          ),
        if (manual.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.space.page,
              context.space.sm,
              context.space.page,
              0,
            ),
            child: Text(l10n.manualTimeEntries, style: context.type.section),
          ),
          for (final s in manual.take(5))
            ListTile(
              dense: true,
              leading: const Icon(AppIcons.time, size: AppIconSize.standard),
              title: Text(formatDuration(s.endedAt!.difference(s.startedAt))),
              subtitle: Text(
                formatRelative(s.startedAt, now, withTime: true, lang: lang),
              ),
              trailing: IconButton(
                tooltip: l10n.manualTimeDelete,
                icon: const Icon(AppIcons.delete),
                onPressed: () =>
                    ref.read(pomodoroRepositoryProvider).deleteSession(s.id),
              ),
            ),
        ],
        _Actions([
          FilledButton.tonalIcon(
            icon: const Icon(AppIcons.play),
            label: Text(l10n.statsStartFocus),
            onPressed: onStart,
          ),
          OutlinedButton.icon(
            icon: const Icon(AppIcons.time),
            label: Text(l10n.manualTimeLog),
            onPressed: onLogTime,
          ),
        ]),
      ],
    );
  }
}
