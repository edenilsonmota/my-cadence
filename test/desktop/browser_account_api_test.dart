import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:http/http.dart' as http;
import 'package:my_cadence/desktop/account/browser_account_api.dart';
import 'package:my_cadence/desktop/account/token_store.dart';
import 'package:my_cadence/features/sync/data/google_account.dart';

class _Endpoints extends AuthEndpoints {
  const _Endpoints(this.base);

  final Uri base;

  @override
  Uri get authorizationEndpoint => base.resolve('/auth');

  @override
  Uri get tokenEndpoint => base.resolve('/token');
}

/// Servidor de login de mentira, em `localhost`.
class FakeGoogle {
  FakeGoogle._(this._server) {
    _server.listen(_handle);
  }

  static Future<FakeGoogle> start() async =>
      FakeGoogle._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;
  final requests = <Map<String, String>>[];
  String scopes = BrowserAccountApi.scopes.join(' ');
  int tokenStatus = 200;

  Uri get base => Uri.parse('http://localhost:${_server.port}');

  static String idToken() {
    String part(Object json) =>
        base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
    final payload = part({
      'sub': '42',
      'email': 'eu@exemplo.com',
      'name': 'João Ação',
    });
    return '${part({'alg': 'none'})}.$payload.x';
  }

  Future<void> _handle(HttpRequest request) async {
    final body = Uri.splitQueryString(await utf8.decodeStream(request));
    requests.add(body);
    request.response
      ..statusCode = tokenStatus
      ..headers.contentType = ContentType.json
      ..write(
        jsonEncode(
          tokenStatus == 200
              ? {
                  'access_token': 'acesso-${requests.length}',
                  'token_type': 'Bearer',
                  'expires_in': 3600,
                  'scope': scopes,
                  if (body['grant_type'] == 'authorization_code') ...{
                    'refresh_token': 'renova',
                    'id_token': idToken(),
                  },
                }
              : {'error': 'invalid_grant'},
        ),
      );
    await request.response.close();
  }

  Future<void> close() => _server.close(force: true);
}

void main() {
  late FakeGoogle google;
  late Directory dir;
  late TokenStore store;
  final pages = <String>[];

  setUp(() async {
    google = await FakeGoogle.start();
    dir = await Directory.systemTemp.createTemp('login');
    store = TokenStore(() async => File('${dir.path}/dados/acesso.json'));
    pages.clear();
  });
  tearDown(() async {
    await google.close();
    await dir.delete(recursive: true);
  });

  /// O "navegador": segue o endereço de volta como a pessoa faria.
  Future<bool> approve(String url) async {
    final query = Uri.parse(url).queryParameters;
    expect(query['code_challenge_method'], 'S256');
    expect(query['scope'], contains(driveAppDataScope));
    final back = Uri.parse(query['redirect_uri']!)
        .replace(queryParameters: {'code': 'codigo', 'state': query['state']});
    pages.add((await http.get(back)).body);
    return true;
  }

  BrowserAccountApi api(
    Future<bool> Function(String) openUrl, {
    Duration timeout = const Duration(seconds: 20),
  }) => BrowserAccountApi(
    store: store,
    openUrl: openUrl,
    clientId: 'cliente',
    clientSecret: 'chave',
    endpoints: _Endpoints(google.base),
    timeout: timeout,
  );

  Matcher authError({bool canceled = false}) => throwsA(
    isA<AccountAuthException>().having((e) => e.canceled, 'canceled', canceled),
  );

  test('entra pelo navegador e guarda o acesso só para o dono', () async {
    final account = await api(approve).signIn();
    expect(
      (account.id, account.email, account.name),
      ('42', 'eu@exemplo.com', 'João Ação'),
    );
    expect(pages.single, contains('voltar para o Cadence'));
    final file = File('${dir.path}/dados/acesso.json');
    expect(await file.readAsString(), isNot(contains('id_token')));
    if (!Platform.isWindows) {
      expect((await file.stat()).mode & 0x1FF, 0x180); // 0600
    }
  });

  test('sem a permissão do Drive, não conecta', () async {
    google.scopes = 'openid email profile';
    await expectLater(api(approve).signIn(), authError());
    expect(await store.read(), isNull);
  });

  test('desistir no navegador é cancelamento', () async {
    await expectLater(
      api((url) async {
        final query = Uri.parse(url).queryParameters;
        final back = Uri.parse(query['redirect_uri']!).replace(
          queryParameters: {'error': 'access_denied', 'state': query['state']},
        );
        await http.get(back);
        return true;
      }).signIn(),
      authError(canceled: true),
    );
  });

  test('fechou o navegador: termina no prazo e libera a porta', () async {
    late Uri back;
    await expectLater(
      api((url) async {
        back = Uri.parse(Uri.parse(url).queryParameters['redirect_uri']!);
        return true;
      }, timeout: const Duration(milliseconds: 300)).signIn(),
      authError(),
    );
    // Ocupar a porta prova que foi liberada (visitá-la poderia cair noutro
    // teste que a tenha pego).
    ServerSocket? socket;
    for (var i = 0; i < 300 && socket == null; i++) {
      try {
        socket = await ServerSocket.bind(
          InternetAddress.loopbackIPv4,
          back.port,
        );
      } on SocketException {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }
    expect(socket, isNotNull);
    await socket?.close();
  });

  test('tentar de novo cancela a espera anterior', () async {
    var opened = 0;
    final google = api((url) async => ++opened == 1 || await approve(url));
    final first = expectLater(google.signIn(), authError(canceled: true));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect((await google.signIn()).id, '42');
    await first;
  });

  test('sem navegador, avisa em vez de esperar', () async {
    await expectLater(api((_) async => false).signIn(), authError());
  });

  test('token recusado pelo Drive: renova sem novo login', () async {
    final google_ = api(approve);
    final account = await google_.signIn();
    (await google_.driveClient(account)).close();
    expect(google.requests, hasLength(1));
    await google_.invalidateDriveToken();
    (await google_.driveClient(account)).close();
    expect(google.requests.last['grant_type'], 'refresh_token');
    expect(google.requests.last['refresh_token'], 'renova');
  });

  test('acesso revogado pede login; Google fora do ar, não', () async {
    final google_ = api(approve);
    final account = await google_.signIn();
    await google_.invalidateDriveToken();
    google.tokenStatus = 400;
    await expectLater(google_.driveClient(account), authError());
    google.tokenStatus = 503;
    await expectLater(
      google_.driveClient(account),
      throwsA(isA<http.ClientException>()),
    );
  });

  test('sair esquece o acesso deste computador sem revogar', () async {
    final google_ = api(approve);
    final account = await google_.signIn();
    await google_.signOut();
    expect(google.requests, hasLength(1));
    await expectLater(google_.driveClient(account), authError());
  });

  group('Google Agenda', () {
    const calendar = calendarReadScope;

    test('pede a permissão a mais e usa o mesmo acesso', () async {
      final google_ = api(approve);
      final account = await google_.signIn();
      await expectLater(google_.calendarClient(account), authError());
      google.scopes = [...BrowserAccountApi.scopes, calendar].join(' ');
      await google_.authorizeCalendar(account);
      (await google_.calendarClient(account)).close();
      (await google_.driveClient(account)).close();
      // Continua valendo depois de renovar.
      await google_.invalidateCalendarToken();
      (await google_.calendarClient(account)).close();
      expect(google.requests.last['grant_type'], 'refresh_token');
      (await google_.calendarClient(account)).close();
    });

    test('recusar ou usar outra conta não mexe no acesso do Drive', () async {
      final google_ = api(approve);
      final account = await google_.signIn();
      await expectLater(google_.authorizeCalendar(account), authError());
      google.scopes = [...BrowserAccountApi.scopes, calendar].join(' ');
      await expectLater(
        google_.authorizeCalendar(
          const AccountInfo(id: 'outra', email: 'outra@exemplo.com'),
        ),
        authError(),
      );
      expect(
        (await store.read())!.credentials.scopes,
        isNot(contains(calendar)),
      );
      (await google_.driveClient(account)).close();
    });
  });
}
