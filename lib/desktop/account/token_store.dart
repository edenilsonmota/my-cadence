import 'dart:convert';
import 'dart:io';

import 'package:googleapis_auth/googleapis_auth.dart';

/// Guarda o acesso ao Google num arquivo só do dono (0600), fora do banco:
/// assim ele nunca vai para as cópias de segurança nem para a nuvem.
class TokenStore {
  TokenStore(this._file);

  final Future<File> Function() _file;

  Future<({String accountId, AccessCredentials credentials})?> read() async {
    final file = await _file();
    if (!await file.exists()) return null;
    try {
      final json = jsonDecode(await file.readAsString()) as Map;
      return (
        accountId: json['accountId']! as String,
        credentials: AccessCredentials.fromJson(
          (json['credentials']! as Map).cast<String, dynamic>(),
        ),
      );
    } on Object {
      return null; // arquivo estragado: é só entrar de novo
    }
  }

  Future<void> write(String accountId, AccessCredentials credentials) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    // Permissão antes do conteúdo, num arquivo novo; a troca é de uma vez.
    final temp = File('${file.path}.novo');
    await temp.writeAsString('');
    if (!Platform.isWindows) {
      final chmod = await Process.run('chmod', ['600', temp.path]);
      if (chmod.exitCode != 0) {
        throw FileSystemException('sem permissão restrita', temp.path);
      }
    }
    await temp.writeAsString(
      jsonEncode({
        'accountId': accountId,
        // O token de identidade só serve no login (nome e foto).
        'credentials': credentials.toJson()..remove('idToken'),
      }),
      flush: true,
    );
    await temp.rename(file.path);
  }

  Future<void> clear() async {
    final file = await _file();
    if (await file.exists()) await file.delete();
  }
}
