/// IDs do cliente OAuth do Google. Vêm de
/// `--dart-define-from-file=config/google.json` (ver `docs/google-cloud.md`);
/// sem eles, o login com Google fica indisponível e o resto do app funciona.
abstract final class GoogleConfig {
  /// ID do cliente **Web** (no Android, o `serverClientId`).
  static const serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// ID do cliente iOS.
  static const iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  /// Cliente do tipo **App para computador**. O Google exige a "chave" na
  /// troca do código, mas não a trata como segredo (vai dentro do programa);
  /// mesmo assim ela não entra no repositório.
  static const desktopClientId = String.fromEnvironment(
    'GOOGLE_DESKTOP_CLIENT_ID',
  );
  static const desktopClientSecret = String.fromEnvironment(
    'GOOGLE_DESKTOP_CLIENT_SECRET',
  );

  static bool get configured => serverClientId.isNotEmpty;
}
