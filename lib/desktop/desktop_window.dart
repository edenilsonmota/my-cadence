import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

/// A janela: fechar só esconde (o app segue na barra do sistema), a não ser
/// que não haja barra ou a pessoa prefira encerrar.
class DesktopWindow with WindowListener {
  DesktopWindow({required this.shouldHide, required this.onQuit});

  static const minimumSize = Size(760, 520);

  /// Fechar a janela mantém o app rodando?
  final Future<bool> Function() shouldHide;
  final Future<void> Function() onQuit;

  Future<void> start() async {
    await windowManager.ensureInitialized();
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
    await windowManager.setMinimumSize(minimumSize);
    await windowManager.setTitle('Cadence');
  }

  Future<void> open() async {
    await windowManager.show();
    await windowManager.focus();
  }

  @override
  Future<void> onWindowClose() async {
    if (await shouldHide()) {
      await windowManager.hide();
    } else {
      await onQuit();
    }
  }

  Future<void> destroy() async {
    windowManager.removeListener(this);
    await windowManager.destroy();
  }
}
