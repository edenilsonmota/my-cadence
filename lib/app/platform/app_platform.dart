import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Recursos que nem toda plataforma tem. O código comum pergunta por eles;
/// nunca pergunta "é celular?".
enum PlatformFeature {
  /// Barra inferior configurável.
  navBar,

  /// Canais, alarmes exatos e bateria do Android.
  alarmDiagnostics,

  /// Avisa e baixa versões novas pelo GitHub.
  updates,

  /// Vibração e tela sempre ligada.
  handheld,

  /// Começa só recebendo os dados da nuvem; enviar é ligado pela pessoa.
  receiveFirst,
}

/// O que muda entre o celular (`lib/mobile/`) e o computador
/// (`lib/desktop/`). O resto do app é comum e não importa nenhuma das duas
/// pastas (`test/app/platform_boundaries_test.dart` garante).
abstract class AppPlatform {
  const AppPlatform();

  Set<PlatformFeature> get features;
  bool has(PlatformFeature feature) => features.contains(feature);

  /// A moldura das telas principais (barra embaixo, ou nada).
  Widget tabShell(StatefulNavigationShell shell);

  /// Moldura que fica em volta de **todas** as telas, inclusive as
  /// empilhadas (o menu lateral fixo do computador). `null`: não há.
  Widget Function(String location, Widget child)? get frame => null;

  /// Ajusta uma tela ao tamanho da plataforma. [wide]: aproveita a largura
  /// toda (Agenda); as outras são colunas de leitura.
  Widget page(Widget child, {bool wide = false}) => child;

  /// Telas que só existem nesta plataforma.
  List<RouteBase> routes(GlobalKey<NavigatorState> overlay) => const [];

  /// Linhas de Ajustes que só existem nesta plataforma.
  List<Widget> settingsRows(BuildContext context) => const [];

  /// O app voltou para a frente.
  void onResume(WidgetRef ref) {}
}

/// Definida na abertura (`runMobile`, `runDesktop`) e nos testes.
final appPlatformProvider = Provider<AppPlatform>(
  (ref) => throw UnimplementedError('defina a plataforma na abertura'),
);
