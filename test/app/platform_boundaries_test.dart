import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Celular, computador e código comum não se misturam:
/// - o comum não conhece `lib/mobile/` nem `lib/desktop/`;
/// - um lado não conhece o outro;
/// - só `lib/main.dart` conhece os dois.
void main() {
  final root = Directory('lib').absolute.uri;
  final directive = RegExp(
    '''^(?:import|export|part)\\s+['"]([^'"]+)['"]''',
    multiLine: true,
  );

  String areaOf(String path) => path.startsWith('mobile/')
      ? 'mobile'
      : path.startsWith('desktop/')
      ? 'desktop'
      : 'comum';

  test('as pastas de cada plataforma ficam separadas', () {
    final problems = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final path = file.absolute.path.substring(root.toFilePath().length);
      if (path == 'main.dart') continue;
      for (final match in directive.allMatches(file.readAsStringSync())) {
        final target = match.group(1)!;
        final String imported;
        if (target.startsWith('package:my_cadence/')) {
          imported = target.substring('package:my_cadence/'.length);
        } else if (target.contains(':')) {
          // Plugins que só existem de um lado.
          const only = {
            'package:tray_manager/': 'desktop',
            'package:window_manager/': 'desktop',
            'package:home_widget/': 'mobile',
          };
          for (final MapEntry(:key, :value) in only.entries) {
            if (target.startsWith(key) && areaOf(path) != value) {
              problems.add('$path usa $target');
            }
          }
          continue;
        } else {
          imported = file.absolute.uri
              .resolve(target)
              .toFilePath()
              .substring(root.toFilePath().length);
        }
        final area = areaOf(imported);
        if (area != 'comum' && area != areaOf(path)) {
          problems.add('$path importa $imported');
        }
      }
    }
    expect(problems, isEmpty);
  });
}
