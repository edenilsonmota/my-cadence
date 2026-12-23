import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Novo identificador UUID v7: gerado no aparelho, sem colisão no sync e
/// ordenável pelo momento de criação.
String newId() => _uuid.v7();

/// Identificador que depende só de [name]: dois aparelhos que registram a
/// mesma coisa chegam à mesma linha, em vez de criar duas.
String stableId(String name) => _uuid.v5(Namespace.url.value, 'cadence:$name');
