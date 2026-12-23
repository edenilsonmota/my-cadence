import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/clock.dart';
import '../../../app/l10n/l10n.dart';
import '../../../app/theme/app_theme.dart';
import '../application/account_controller.dart';
import '../application/sync_service.dart';
import '../application/sync_status.dart';
import 'account_avatar.dart';
import 'account_sheet.dart';

/// A conta e o estado da sincronização numa linha só (topo do menu e de
/// Ajustes). Toque abre "Conta e sincronização".
class AccountCard extends ConsumerWidget {
  const AccountCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final colors = context.colors;
    final account = ref.watch(accountProvider).value;
    final info = account?.account;
    final status = ref.watch(syncServiceProvider);
    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: context.radius.lgAll,
      child: InkWell(
        borderRadius: context.radius.lgAll,
        onTap: () => showAccountSheet(context),
        child: Padding(
          padding: EdgeInsets.all(space.md),
          child: Row(
            children: [
              if (info == null)
                SizedBox.square(
                  dimension: 40,
                  child: Icon(AppIcons.cloud, color: colors.primary),
                )
              else
                AccountFace(account: info, photo: account?.photo, size: 40),
              SizedBox(width: space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info == null
                          ? l10n.accountConnect
                          : info.name ?? info.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium,
                    ),
                    Text(
                      info == null
                          ? l10n.accountConnectHint
                          : syncStatusLine(
                              l10n,
                              status,
                              ref.watch(clockProvider)(),
                            ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall!.copyWith(
                        color: status.phase == SyncPhase.error
                            ? context.palette.danger.strong
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: space.sm),
              Icon(
                AppIcons.chevronRight,
                size: AppIconSize.standard,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O estado em uma frase: "Sincronizado há 5 min", "Sem conexão…".
String syncStatusLine(AppLocalizations l10n, SyncStatus status, DateTime now) {
  final last = status.lastSyncAt;
  return switch (status.phase) {
    SyncPhase.syncing => l10n.syncStatusSyncing,
    SyncPhase.offline => l10n.syncStatusOffline,
    SyncPhase.pending => l10n.syncStatusPending,
    SyncPhase.error => status.message ?? l10n.syncStatusError,
    _ when last != null && !status.sends => l10n.syncStatusReceivedAgo(
      _ago(l10n, last, now),
    ),
    _ when last != null => l10n.syncStatusSyncedAgo(_ago(l10n, last, now)),
    _ => l10n.syncStatusNever,
  };
}

/// "agora há pouco", "há 5 min", "há 2 h", "há 3 dias" no idioma do app.
String _ago(AppLocalizations l10n, DateTime last, DateTime now) {
  final d = now.difference(last);
  if (d.inMinutes < 1) return l10n.syncAgoNow;
  if (d.inHours < 1) return l10n.syncAgoMinutes(d.inMinutes);
  if (d.inDays < 1) return l10n.syncAgoHours(d.inHours);
  return l10n.syncAgoDays(d.inDays);
}
