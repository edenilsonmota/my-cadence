import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/clock.dart';
import '../../../app/l10n/l10n.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/google_calendar_icon.dart';
import '../../../core/dates.dart';
import '../../../shared/widgets/form_controls.dart';
import '../../../shared/widgets/tab_scaffold.dart';
import '../../sync/data/google_account.dart';
import '../../sync/presentation/account_card.dart';
import '../data/google_calendar_api.dart';
import '../google_calendar_providers.dart';

/// Ajustes → Sincronizar Google Agenda: ligar, o aviso de que é só para ver e
/// quais agendas aparecem.
class GoogleCalendarPage extends ConsumerWidget {
  const GoogleCalendarPage({super.key});

  static Future<void> _enable(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(googleCalendarProvider.notifier).enable();
    } on AccountAuthException catch (e) {
      if (e.canceled) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final google =
        ref.watch(googleCalendarProvider).value ?? const GoogleCalendarState();
    final controller = ref.read(googleCalendarProvider.notifier);
    final connected = google.accountId != null;
    final muted = context.text.bodyMedium!.copyWith(
      color: context.colors.onSurfaceVariant,
    );

    return ListPage(
      title: l10n.googleCalendarName,
      children: [
        if (!connected) ...[
          const AccountCard(),
          Padding(
            padding: EdgeInsets.symmetric(vertical: space.md),
            child: Text(l10n.googleCalendarNeedsAccount, style: muted),
          ),
        ],
        Dimmed(
          dimmed: !connected || (google.loading && !google.enabled),
          child: SwitchRow(
            label: l10n.googleCalendarTitle,
            detail: google.loading && !google.enabled
                ? l10n.googleCalendarWaiting
                : l10n.googleCalendarSwitchHint,
            value: google.enabled,
            onChanged: (on) =>
                on ? _enable(context, ref) : controller.disable(),
          ),
        ),
        Container(
          margin: EdgeInsets.only(top: space.lg),
          padding: EdgeInsets.all(space.lg),
          decoration: BoxDecoration(
            color: context.colors.surfaceContainerHigh,
            borderRadius: context.radius.lgAll,
          ),
          child: Row(
            children: [
              const GoogleCalendarIcon(size: AppIconSize.feature),
              SizedBox(width: space.lg),
              Expanded(
                child: Text(
                  l10n.googleCalendarNotice,
                  style: context.text.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        if (google.enabled) ...[
          if (google.calendars.isNotEmpty)
            ListPageTitle(l10n.googleCalendarCalendars),
          for (final c in google.calendars)
            ChoiceRow(
              multiple: true,
              label: c.name,
              dotColor: context.palette.of(PaletteKey.nearest(c.rgb)).strong,
              selected: google.shows(c),
              onTap: () => controller.show(c, on: !google.shows(c)),
            ),
          SizedBox(height: space.lg),
          Text(_status(context, ref, google), style: muted),
          SizedBox(height: space.sm),
          Align(
            alignment: Alignment.centerLeft,
            child:
                google.problem == GoogleCalendarProblem.unauthorized &&
                    !google.loading
                ? FilledButton(
                    onPressed: () => _enable(context, ref),
                    child: Text(l10n.googleCalendarAuthorize),
                  )
                : TextButton.icon(
                    onPressed: google.loading ? null : controller.refresh,
                    icon: const Icon(AppIcons.sync),
                    label: Text(l10n.googleCalendarRefresh),
                  ),
          ),
        ],
      ],
    );
  }

  static String _status(
    BuildContext context,
    WidgetRef ref,
    GoogleCalendarState s,
  ) {
    final l10n = context.l10n;
    if (s.loading) return l10n.googleCalendarLoading;
    if (s.problem case final problem?) {
      return switch (problem) {
        GoogleCalendarProblem.offline => l10n.googleCalendarOffline,
        GoogleCalendarProblem.unauthorized => l10n.googleCalendarUnauthorized,
        GoogleCalendarProblem.notEnabled => l10n.googleCalendarNotEnabled,
        GoogleCalendarProblem.other => l10n.googleCalendarFailed,
      };
    }
    final now = ref.watch(clockProvider)();
    final at = s.updatedAt(now);
    return at == null
        ? l10n.googleCalendarLoading
        : l10n.googleCalendarUpdated(
            formatRelative(at, now, withTime: true, lang: context.lang),
          );
  }
}
