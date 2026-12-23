import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:tray_manager/tray_manager.dart';

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/theme_providers.dart';
import '../../data/db/enums.dart';
import '../../data/providers.dart';
import '../../features/pomodoro/pomodoro_controller.dart';
import '../../features/tasks/task_providers.dart';
import 'tray_icon.dart';
import 'tray_model.dart';

/// Textos do idioma do app fora da árvore de widgets.
AppLocalizations desktopL10n(ProviderContainer container) {
  final locale = container.read(appLocaleProvider);
  return lookupAppLocalizations(
    Locale(
      resolveLangCode(
        locale,
        systemCode:
            WidgetsBinding.instance.platformDispatcher.locale.languageCode,
      ),
    ),
  );
}

/// Mantém o ícone da barra do sistema em dia com o Pomodoro e as tarefas de
/// hoje, e executa o que se escolhe no menu dele.
class TrayController with TrayListener {
  TrayController(
    this._container, {
    required Directory iconDirectory,
    required this.onCommand,
  }) : _painter = TrayIconPainter(iconDirectory);

  final ProviderContainer _container;
  final TrayIconPainter _painter;

  /// Comandos que mexem na janela ou nas rotas (os do Pomodoro ficam aqui).
  final void Function(TrayCommand command, String? taskId) onCommand;

  Timer? _tick;
  final List<ProviderSubscription<Object?>> _subscriptions = [];
  TrayIcon? _icon;
  Brightness? _brightness;
  Object? _accent;
  String? _title;
  List<TrayEntry>? _entries;
  bool _updating = false;
  bool _again = false;

  /// O sistema aceitou o ícone. Sem ele, fechar a janela encerra o app.
  bool get available => _available;
  bool _available = false;

  Future<void> start() async {
    await _painter.clear();
    trayManager.addListener(this);
    void listen<T>(ProviderListenable<T> provider) =>
        _subscriptions.add(_container.listen<T>(provider, (_, _) => refresh()));
    listen(pomodoroControllerProvider);
    listen(todayTasksProvider);
    listen(overdueTasksProvider);
    listen(appLocaleProvider);
    listen(themeSettingsProvider);
    // O app pode ficar só na barra, sem nenhuma tela batendo o relógio.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final pomodoro = _container.read(pomodoroControllerProvider);
      if (pomodoro.running == null || pomodoro.isPaused) return;
      _container.read(pomodoroControllerProvider.notifier).checkDue();
      refresh();
    });
    await refresh();
  }

  Future<void> refresh() async {
    if (_updating) {
      _again = true;
      return;
    }
    _updating = true;
    try {
      do {
        _again = false;
        await _apply();
      } while (_again);
    } on Object catch (e) {
      // Sem barra de ícones (ou sem a biblioteca dela): segue sem o ícone.
      if (e is MissingPluginException || e is PlatformException) {
        _available = false;
      } else {
        rethrow;
      }
    } finally {
      _updating = false;
    }
  }

  Future<void> _apply() async {
    final pomodoro = _container.read(pomodoroControllerProvider);
    final running = pomodoro.running;
    final focus = running?.taskId == null
        ? null
        : await _container
              .read(tasksRepositoryProvider)
              .getTask(running!.taskId!);
    final model = buildTrayModel(
      pomodoro: pomodoro,
      now: _container.read(clockProvider)(),
      tasks: trayTasks(
        _container.read(overdueTasksProvider).value ?? const [],
        _container.read(todayTasksProvider).value ?? const [],
      ),
      l10n: desktopL10n(_container),
      focusTitle: focus?.title,
    );

    final accent = _container.read(themeSettingsProvider).accent;
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    if (model.icon != _icon || accent != _accent || brightness != _brightness) {
      final colors = buildTheme(brightness, accent: accent).colorScheme;
      final path = await _painter.draw(model.icon, colors);
      await trayManager.setIcon(path);
      _available = true;
      _icon = model.icon;
      _accent = accent;
      _brightness = brightness;
    }
    if (model.title != _title) {
      // Linux mostra ao lado do ícone; Windows, ao passar o mouse.
      if (Platform.isWindows) {
        await trayManager.setToolTip(
          model.title.isEmpty ? 'Cadence' : model.title,
        );
      } else {
        await trayManager.setTitle(model.title);
      }
      _title = model.title;
    }
    // Refazer o menu o fecharia se estiver aberto: só quando muda mesmo.
    if (!_sameEntries(model.entries)) {
      await trayManager.setContextMenu(
        Menu(
          items: [
            for (final e in model.entries)
              if (e.isSeparator)
                MenuItem.separator()
              else
                MenuItem(
                  label: e.label,
                  disabled: e.command == null,
                  onClick: (_) => _run(e),
                ),
          ],
        ),
      );
      _entries = model.entries;
    }
  }

  bool _sameEntries(List<TrayEntry> next) {
    final current = _entries;
    if (current == null || current.length != next.length) return false;
    for (var i = 0; i < next.length; i++) {
      if (current[i] != next[i]) return false;
    }
    return true;
  }

  void _run(TrayEntry entry) {
    final pomodoro = _container.read(pomodoroControllerProvider.notifier);
    switch (entry.command) {
      case TrayCommand.startFocus:
        pomodoro.start(PomodoroKind.foco);
      case TrayCommand.startNext:
        final state = _container.read(pomodoroControllerProvider);
        pomodoro.start(state.suggestedNext, taskId: state.finished?.taskId);
      case TrayCommand.pause:
        pomodoro.pause();
      case TrayCommand.resume:
        pomodoro.resume();
      case TrayCommand.stop:
        pomodoro.stop();
      case final command?:
        onCommand(command, entry.taskId);
      case null:
        break;
    }
  }

  // Windows e macOS: o clique chega aqui (no Linux a barra já abre o menu).
  @override
  void onTrayIconMouseDown() => onCommand(TrayCommand.open, null);

  @override
  void onTrayIconRightMouseDown() => trayManager.popUpContextMenu();

  Future<void> dispose() async {
    _tick?.cancel();
    for (final s in _subscriptions) {
      s.close();
    }
    trayManager.removeListener(this);
    try {
      await trayManager.destroy();
    } on Object {
      // Já não havia ícone.
    }
  }
}
