import 'dart:async';
import 'dart:convert';

import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

import '../../app/config/google_config.dart';
import '../../features/sync/data/google_account.dart';
import 'token_store.dart';

/// Login do Google no computador: abre o navegador, a pessoa entra lá, e o
/// Google devolve a resposta para um endereço local (`localhost`) que só
/// existe durante o login. O app nunca vê a senha.
class BrowserAccountApi implements GoogleAccountApi {
  BrowserAccountApi({
    required this.store,
    required this.openUrl,
    this.clientId = GoogleConfig.desktopClientId,
    this.clientSecret = GoogleConfig.desktopClientSecret,
    this.endpoints = const GoogleAuthEndpoints(),
    this.newClient = http.Client.new,
    this.timeout = const Duration(minutes: 5),
  });

  final TokenStore store;
  final Future<bool> Function(String url) openUrl;
  final String clientId;
  final String clientSecret;
  final AuthEndpoints endpoints;
  final http.Client Function() newClient;

  /// Quanto esperar pela pessoa no navegador.
  final Duration timeout;

  static const scopes = ['openid', 'email', 'profile', driveAppDataScope];

  ClientId get _client => ClientId(clientId, clientSecret);

  /// Encerra o login que está esperando no navegador, se houver.
  void Function()? _cancelWaiting;

  @override
  bool get configured => clientId.isNotEmpty;

  @override
  bool get usesBrowser => true;

  @override
  Future<AccountInfo> signIn() async {
    final (:account, :credentials) = await _consent(scopes);
    await store.write(account.id, credentials);
    return account;
  }

  /// Novo consentimento, com a agenda a mais. O acesso guardado (que é
  /// também o do Drive) só é trocado se a conta for a mesma e a permissão
  /// tiver sido dada.
  @override
  Future<void> authorizeCalendar(AccountInfo account) async {
    final result = await _consent(const [...scopes, calendarReadScope]);
    if (result.account.id != account.id) {
      throw AccountAuthException(
        'Escolha no navegador a mesma conta: ${account.email}.',
      );
    }
    if (!result.credentials.scopes.contains(calendarReadScope)) {
      throw const AccountAuthException(_calendarDenied);
    }
    await store.write(account.id, result.credentials);
  }

  static const _calendarDenied =
      'Falta a permissão para ver o Google Agenda. Tente de novo e deixe a '
      'opção marcada.';

  @override
  Future<http.Client> calendarClient(AccountInfo account) async {
    final saved = await store.read();
    if (saved == null ||
        !saved.credentials.scopes.contains(calendarReadScope)) {
      throw const AccountAuthException(_calendarDenied);
    }
    return driveClient(account);
  }

  /// O token é um só para o Drive e a agenda.
  @override
  Future<void> invalidateCalendarToken() => invalidateDriveToken();

  /// Abre o navegador e espera a pessoa autorizar [scopes].
  Future<({AccountInfo account, AccessCredentials credentials})> _consent(
    List<String> scopes,
  ) async {
    if (!configured) {
      throw const AccountAuthException(
        'Login com Google ainda não configurado neste app.',
      );
    }
    // Clicou de novo (fechou o navegador sem terminar): vale o novo.
    _cancelWaiting?.call();
    final cancelled = Completer<AccessCredentials>();
    Uri? callback;
    void cancel(String message, {bool canceled = false}) {
      if (cancelled.isCompleted) return;
      cancelled.completeError(
        AccountAuthException(message, canceled: canceled),
      );
      if (callback case final uri?) unawaited(_close(uri));
    }

    void cancelThis() => cancel('Login cancelado.', canceled: true);
    _cancelWaiting = cancelThis;
    final timer = Timer(timeout, () => cancel('O login demorou demais.'));
    final client = newClient();
    try {
      final flow = obtainAccessCredentialsViaUserConsent(
        _client,
        scopes,
        client,
        (url) {
          final query = Uri.parse(url).queryParameters;
          callback = Uri.parse(query['redirect_uri']!).replace(
            queryParameters: {
              'error': 'access_denied',
              'state': query['state'],
            },
          );
          unawaited(
            openUrl(url).then((opened) {
              if (!opened) cancel('Não foi possível abrir o navegador.');
            }, onError: (_) => cancel('Não foi possível abrir o navegador.')),
          );
        },
        authEndpoints: endpoints,
        customPostAuthPage: _donePage,
      );
      final credentials = await Future.any([flow, cancelled.future]);
      final account = accountFromIdToken(credentials.idToken);
      if (account == null || credentials.refreshToken == null) {
        throw const AccountAuthException(
          'O Google não devolveu os dados da conta. Tente de novo.',
        );
      }
      if (!credentials.scopes.contains(driveAppDataScope)) {
        throw const AccountAuthException(
          'Falta a permissão do Google Drive. Entre de novo e deixe a opção '
          'marcada.',
        );
      }
      return (account: account, credentials: credentials);
    } on UserConsentException {
      throw const AccountAuthException('Login cancelado.', canceled: true);
    } on AuthorizationCallbackException {
      throw const AccountAuthException('A resposta do login não confere.');
    } on ServerRequestFailedException {
      throw const AccountAuthException('O Google recusou o login.');
    } on http.ClientException {
      throw const AccountAuthException('Sem conexão com a internet.');
    } finally {
      timer.cancel();
      if (identical(_cancelWaiting, cancelThis)) _cancelWaiting = null;
      client.close();
    }
  }

  /// O endereço local da biblioteca só fecha quando recebe uma visita: faz a
  /// visita com "acesso negado" (nada é autorizado).
  static Future<void> _close(Uri callback) async {
    final client = http.Client();
    try {
      await client.get(callback).timeout(const Duration(seconds: 2));
    } on Object {
      // Já tinha fechado.
    } finally {
      client.close();
    }
  }

  /// Só esquece o acesso **neste** computador. Não revoga no Google: a
  /// autorização é do projeto inteiro, e derrubaria também o celular.
  @override
  Future<void> signOut() => store.clear();

  @override
  Future<http.Client> driveClient(AccountInfo account) async {
    final saved = await store.read();
    if (saved == null || saved.accountId != account.id) {
      throw const AccountAuthException('Entre novamente com o Google.');
    }
    var credentials = saved.credentials;
    if (credentials.accessToken.hasExpired) {
      final client = newClient();
      try {
        credentials = await refreshCredentials(
          _client,
          credentials,
          client,
          authEndpoints: endpoints,
        );
      } on ServerRequestFailedException catch (e) {
        // 4xx: acesso revogado ou vencido. 5xx: problema do Google, tenta
        // depois.
        if ((e.statusCode ?? 0) >= 500) {
          throw http.ClientException('Google respondeu ${e.statusCode}');
        }
        throw const AccountAuthException(
          'O acesso ao Google Drive expirou. Entre novamente.',
        );
      } finally {
        client.close();
      }
      await store.write(account.id, credentials);
    }
    return authenticatedClient(
      newClient(),
      credentials,
      closeUnderlyingClient: true,
    );
  }

  /// O Drive recusou o token: marca como vencido para o próximo pedir outro.
  @override
  Future<void> invalidateDriveToken() async {
    final saved = await store.read();
    if (saved == null) return;
    final token = saved.credentials.accessToken;
    await store.write(
      saved.accountId,
      AccessCredentials(
        AccessToken(
          token.type,
          token.data,
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        ),
        saved.credentials.refreshToken,
        saved.credentials.scopes,
      ),
    );
  }
}

/// Conta a partir do token de identidade. Ele chega direto do Google por
/// HTTPS, então basta ler o conteúdo.
AccountInfo? accountFromIdToken(String? token) {
  final parts = token?.split('.');
  if (parts == null || parts.length != 3) return null;
  try {
    final json = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    ) as Map;
    return AccountInfo(
      id: json['sub']! as String,
      email: json['email']! as String,
      name: json['name'] as String?,
      photoUrl: json['picture'] as String?,
    );
  } on Object {
    return null;
  }
}

const _donePage = '''
<!DOCTYPE html>
<html lang="pt-BR">
<head><meta charset="utf-8"><title>Cadence</title>
<style>
body{font:18px system-ui,sans-serif;display:grid;place-items:center;
min-height:90vh;margin:0;text-align:center;color-scheme:light dark}
</style></head>
<body><div><h1>Tudo certo</h1>
<p>Pode fechar esta aba e voltar para o Cadence.</p></div></body>
</html>''';
