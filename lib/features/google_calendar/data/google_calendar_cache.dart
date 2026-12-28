import 'dart:convert';
import 'dart:io';

import '../domain/google_event.dart';

/// Os eventos de um ano e quando foram buscados.
class GoogleYear {
  const GoogleYear({required this.fetchedAt, required this.events});

  final DateTime fetchedAt;
  final List<GoogleEvent> events;
}

/// O que já foi buscado, para aparecer também sem internet.
class GoogleCalendarData {
  const GoogleCalendarData({
    required this.accountId,
    this.calendars = const [],
    this.years = const {},
  });

  factory GoogleCalendarData.decode(String text) {
    final json = (jsonDecode(text) as Map).cast<String, Object?>();
    Iterable<Map<String, Object?>> maps(Object? list) =>
        (list! as List).map((m) => (m as Map).cast<String, Object?>());
    return GoogleCalendarData(
      accountId: json['account']! as String,
      calendars: [
        for (final c in maps(json['calendars'])) GoogleCalendarInfo.fromJson(c),
      ],
      years: {
        for (final y in maps(json['years']))
          y['year']! as int: GoogleYear(
            fetchedAt: DateTime.fromMillisecondsSinceEpoch(
              y['fetchedAt']! as int,
            ),
            events: [
              for (final e in maps(y['events'])) GoogleEvent.fromJson(e),
            ],
          ),
      },
    );
  }

  final String accountId;
  final List<GoogleCalendarInfo> calendars;
  final Map<int, GoogleYear> years;

  String encode() => jsonEncode({
    'account': accountId,
    'calendars': [for (final c in calendars) c.toJson()],
    'years': [
      for (final MapEntry(key: year, value: y) in years.entries)
        {
          'year': year,
          'fetchedAt': y.fetchedAt.millisecondsSinceEpoch,
          'events': [for (final e in y.events) e.toJson()],
        },
    ],
  });
}

/// Arquivo só deste aparelho: fica fora do banco e da sincronização.
abstract interface class GoogleCalendarCache {
  Future<GoogleCalendarData?> read();
  Future<void> write(GoogleCalendarData data);
  Future<void> clear();
}

class FileGoogleCalendarCache implements GoogleCalendarCache {
  FileGoogleCalendarCache(this.directory);

  final Future<Directory> Function() directory;

  Future<File> _file() async =>
      File('${(await directory()).path}/google_calendar.json');

  @override
  Future<GoogleCalendarData?> read() async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      return GoogleCalendarData.decode(await file.readAsString());
    } on Object {
      return null; // arquivo estragado: busca de novo
    }
  }

  @override
  Future<void> write(GoogleCalendarData data) async {
    final file = await _file();
    // Troca de uma vez, para nunca ficar pela metade.
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(data.encode(), flush: true);
    await temp.rename(file.path);
  }

  @override
  Future<void> clear() async {
    final file = await _file();
    if (await file.exists()) await file.delete();
  }
}
