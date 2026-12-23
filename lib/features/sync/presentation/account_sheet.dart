import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/clock.dart';
import '../../../app/l10n/l10n.dart';
import '../../../app/platform/app_platform.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/dates.dart';
import '../../../shared/widgets/form_controls.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/text_input_dialog.dart';
import '../application/account_controller.dart';
import '../application/sync_service.dart';
import '../application/sync_status.dart';
import '../data/google_account.dart';
import '../sync_providers.dart';
import 'account_avatar.dart';
import 'account_card.dart';
import 'backup_actions.dart';

/// Folha "Conta e sincronização" (toque no avatar).
Future<void> showAccountSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AccountSheet(),
    );

void _snack(ScaffoldMessengerState messenger, String text) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Conecta (ou troca de conta) e, se houver dados dos dois lados, pergunta
/// se junta ou usa só os da nuvem.
Future<void> connectFlow(
  BuildContext context,
  WidgetRef ref, {
  bool switching = false,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  // O trecho da folha que chamou some ao conectar (vira o "conectado"):
  // depois dos awaits, use o container, não o `ref` do widget.
  final container = ProviderScope.containerOf(context, listen: false);
  final flag = container.read(awaitingFirstChoiceProvider.notifier);
  final account = container.read(accountProvider.notifier);
  flag.set(true);
  try {
    try {
      if (switching) {
        await account.switchAccount();
      } else {
        await account.connect();
      }
    } on AccountAuthException catch (e) {
      if (!e.canceled) _snack(messenger, e.message);
      return;
    }
    final engine = container.read(syncEngineProvider);
    final repo = container.read(snapshotRepositoryProvider);
    bool remote;
    try {
      remote = await engine.remoteExists();
    } on Object {
      remote = false; // offline: o sync automático junta depois
    }
    if (remote && await repo.hasUserData() && context.mounted) {
      final choice = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.syncCloudHasData),
          content: Text(
            switching
                ? l10n.syncCloudHasDataOtherAccount
                : l10n.syncCloudHasDataThisAccount,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop('cancelar'),
              child: Text(l10n.actionCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop('nuvem'),
              child: Text(l10n.syncUseCloudOnly),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop('juntar'),
              child: Text(l10n.syncMerge),
            ),
          ],
        ),
      );
      switch (choice) {
        case 'nuvem':
          await container
              .read(syncServiceProvider.notifier)
              .replaceWithRemote();
          _snack(messenger, l10n.syncCloudLoaded);
          return;
        case 'juntar':
          break;
        default:
          await account.disconnect();
          return;
      }
    }
  } finally {
    flag.set(false);
  }
  await container.read(syncServiceProvider.notifier).sync();
}

class _AccountSheet extends ConsumerWidget {
  const _AccountSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final account = ref.watch(accountProvider).value;
    final info = account?.account;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(space.page, 0, space.page, space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (info == null)
              _Disconnected(
                configured: account?.configured ?? false,
                waiting: account?.busy ?? false,
              )
            else
              _Connected(info: info),
            _SheetTitle(l10n.settingsBackup),
            LinkRow(
              icon: AppIcons.export,
              label: l10n.settingsExportJson,
              onTap: () => exportJsonFlow(context, ref),
            ),
            LinkRow(
              icon: AppIcons.import,
              label: l10n.settingsImportJson,
              onTap: () => importJsonFlow(context, ref),
            ),
            LinkRow(
              icon: AppIcons.history,
              label: l10n.backupRestoreCopy,
              detail: l10n.backupDailyCopyHint,
              onTap: () => restoreCopyFlow(context, ref),
            ),
            _SheetTitle(l10n.syncDeviceSection),
            const _DeviceRows(),
          ],
        ),
      ),
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SectionHeader(
    text,
    padding: EdgeInsets.only(top: context.space.xxl, bottom: context.space.xs),
  );
}

/// Quadro do estado da sincronização, no topo da folha.
class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.space.lg),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainerHigh,
      borderRadius: context.radius.xlAll,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _Disconnected extends ConsumerWidget {
  const _Disconnected({required this.configured, required this.waiting});

  final bool configured;

  /// Login em andamento.
  final bool waiting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final muted = context.text.bodyMedium!.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    final inBrowser =
        waiting && ref.watch(googleAccountApiProvider).usesBrowser;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.accountTooltip, style: context.text.headlineSmall),
        SizedBox(height: space.lg),
        _Panel(
          children: [
            Row(
              children: [
                Icon(
                  AppIcons.cloud,
                  size: AppIconSize.action,
                  color: context.colors.primary,
                ),
                SizedBox(width: space.md),
                Expanded(
                  child: Text(
                    l10n.syncWithDrive,
                    style: context.text.titleMedium,
                  ),
                ),
              ],
            ),
            SizedBox(height: space.sm),
            Text(l10n.syncDriveExplain, style: muted),
            SizedBox(height: space.lg),
            FilledButton.icon(
              icon: const Icon(AppIcons.account),
              label: Text(
                inBrowser ? l10n.syncOpenBrowserAgain : l10n.syncConnectGoogle,
              ),
              onPressed: configured ? () => connectFlow(context, ref) : null,
            ),
            if (inBrowser) ...[
              SizedBox(height: space.sm),
              Text(l10n.syncFinishInBrowser, style: muted),
            ],
            if (!configured) ...[
              SizedBox(height: space.sm),
              Text(l10n.syncNotConfigured, style: muted),
            ],
          ],
        ),
      ],
    );
  }
}

class _Connected extends ConsumerWidget {
  const _Connected({required this.info});

  final AccountInfo info;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final space = context.space;
    final colors = context.colors;
    final status = ref.watch(syncServiceProvider);
    final service = ref.read(syncServiceProvider.notifier);
    final photo = ref.watch(accountProvider).value?.photo;
    final syncing = status.phase == SyncPhase.syncing;
    final muted = context.text.bodyMedium!.copyWith(
      color: colors.onSurfaceVariant,
    );
    final (icon, tone) = switch (status.phase) {
      SyncPhase.error => (AppIcons.error, context.palette.danger.strong),
      SyncPhase.offline => (AppIcons.cloudOff, colors.onSurfaceVariant),
      SyncPhase.pending ||
      SyncPhase.syncing => (AppIcons.cloud, colors.onSurfaceVariant),
      _ => (AppIcons.synced, colors.primary),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AccountFace(account: info, photo: photo, size: 52),
            SizedBox(width: space.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (info.name case final name?)
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleLarge,
                    ),
                  Text(
                    info.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: space.lg),
        _Panel(
          children: [
            Row(
              children: [
                Icon(icon, size: AppIconSize.action, color: tone),
                SizedBox(width: space.md),
                Expanded(
                  child: Text(
                    syncStatusLine(l10n, status, ref.watch(clockProvider)()),
                    style: context.text.titleMedium!.copyWith(
                      color: status.phase == SyncPhase.error ? tone : null,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: space.lg),
            if (status.needsSignIn)
              FilledButton.icon(
                icon: const Icon(AppIcons.account),
                label: Text(l10n.syncSignInAgain),
                onPressed: () => connectFlow(context, ref),
              )
            else if (status.needsReplace)
              FilledButton.icon(
                icon: const Icon(AppIcons.cloud),
                label: Text(l10n.syncUseCloudData),
                onPressed: service.replaceWithRemote,
              )
            else
              FilledButton.icon(
                icon: const Icon(AppIcons.sync),
                label: Text(l10n.syncNow),
                onPressed: syncing ? null : service.sync,
              ),
          ],
        ),
        SizedBox(height: space.sm),
        SwitchRow(
          label: l10n.syncAuto,
          detail: l10n.syncAutoHint,
          value: status.autoSync,
          onChanged: service.setAutoSync,
        ),
        if (ref.watch(appPlatformProvider).has(PlatformFeature.receiveFirst))
          SwitchRow(
            label: l10n.syncSend,
            detail: l10n.syncSendHint,
            value: status.sends,
            onChanged: service.setSends,
          ),
        LinkRow(
          icon: AppIcons.switchAccount,
          label: l10n.syncSwitchAccount,
          onTap: () => connectFlow(context, ref, switching: true),
        ),
        LinkRow(
          icon: AppIcons.signOut,
          label: l10n.syncDisconnect,
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            await ref.read(accountProvider.notifier).disconnect();
            _snack(messenger, l10n.syncDisconnected);
          },
        ),
      ],
    );
  }
}

/// Nome deste aparelho (editável) e o log de sync.
class _DeviceRows extends ConsumerStatefulWidget {
  const _DeviceRows();

  @override
  ConsumerState<_DeviceRows> createState() => _DeviceRowsState();
}

class _DeviceRowsState extends ConsumerState<_DeviceRows> {
  String? _name;

  @override
  void initState() {
    super.initState();
    ref
        .read(snapshotRepositoryProvider)
        .customDeviceName()
        .then((n) => mounted ? setState(() => _name = n) : null);
  }

  Future<void> _rename() async {
    final snapshots = ref.read(snapshotRepositoryProvider);
    final name = await showTextInputDialog(
      context,
      title: context.l10n.syncDeviceName,
      label: context.l10n.reviewNameLabel,
      confirmLabel: context.l10n.actionSave,
      initialValue: _name ?? '',
    );
    if (name == null) return;
    await snapshots.setDeviceName(name);
    if (mounted) setState(() => _name = name);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      LinkRow(
        icon: AppIcons.device,
        label: context.l10n.syncDeviceName,
        detail: _name,
        onTap: _rename,
      ),
      LinkRow(
        icon: AppIcons.info,
        label: context.l10n.syncLog,
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => const _SyncLogDialog(),
        ),
      ),
    ],
  );
}

class _SyncLogDialog extends ConsumerWidget {
  const _SyncLogDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(syncLogProvider).value ?? const [];
    final today = DateTime.now();
    return AlertDialog(
      title: Text(context.l10n.syncLog),
      content: SizedBox(
        width: double.maxFinite,
        child: entries.isEmpty
            ? Text(context.l10n.syncLogEmpty)
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final e in entries)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${formatRelative(e.at, today, withTime: true, lang: context.lang)} · '
                        '${e.result} · ${e.millis} ms',
                      ),
                      subtitle: e.detail == null ? null : Text(e.detail!),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.actionClose),
        ),
      ],
    );
  }
}
