import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/l10n/l10n.dart';
import '../data/providers.dart';
import '../shared/widgets/form_controls.dart';
import '../shared/widgets/tab_scaffold.dart';

/// Ajustes só deste computador (prefixo `device.`: não sincronizam).
abstract final class DesktopKeys {
  static const keepInTray = 'device.desktopKeepInTray';
  static const taskReminders = 'device.desktopTaskReminders';
}

StreamProvider<bool> _flag(String key) => StreamProvider<bool>(
  (ref) => ref
      .watch(settingsRepositoryProvider)
      .watchString(key)
      .map((v) => v != 'false'),
);

final keepInTrayProvider = _flag(DesktopKeys.keepInTray);
final desktopRemindersProvider = _flag(DesktopKeys.taskReminders);

/// Seção "Neste computador" em Ajustes.
class DesktopSettingsSection extends ConsumerWidget {
  const DesktopSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final repo = ref.read(settingsRepositoryProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListPageTitle(l10n.desktopSection),
        SwitchRow(
          label: l10n.desktopKeepInTray,
          detail: l10n.desktopKeepInTrayHint,
          value: ref.watch(keepInTrayProvider).value ?? true,
          onChanged: (v) => repo.setString(DesktopKeys.keepInTray, '$v'),
        ),
        SwitchRow(
          label: l10n.desktopReminders,
          detail: l10n.desktopRemindersHint,
          value: ref.watch(desktopRemindersProvider).value ?? true,
          onChanged: (v) => repo.setString(DesktopKeys.taskReminders, '$v'),
        ),
      ],
    );
  }
}
