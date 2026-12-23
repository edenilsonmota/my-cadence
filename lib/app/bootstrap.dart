import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../core/time_zone.dart';
import '../data/db/database.dart';
import '../data/providers.dart';
import '../data/repositories/settings_repository.dart';
import '../features/sync/sync_providers.dart';
import 'app.dart';
import 'l10n/locale_providers.dart';
import 'l10n/locale_settings.dart';
import 'nav_tabs.dart';
import 'nav_tabs_providers.dart';
import 'platform/app_platform.dart';
import 'theme/theme_providers.dart';
import 'theme/theme_settings.dart';

/// Parte da abertura comum ao celular e ao computador: abre o banco e lê o
/// que precisa estar pronto antes do primeiro quadro.
Future<ProviderContainer> bootstrap({
  required AppPlatform platform,
  required AppDatabase db,
  List<Override> overrides = const [],
}) async {
  _registerFontLicenses();
  await initTimeZone();

  final settings = SettingsRepository(db.settingsDao);
  final initialTabs = parseNavTabs(await settings.getString(navTabsSettingKey));
  final initialTheme = ThemeSettings(
    mode: ThemeSettings.parseThemeMode(
      await settings.getString(themeModeSettingKey),
    ),
    accent: ThemeSettings.parseAccentColor(
      await settings.getString(accentColorSettingKey),
    ),
    lightsOut: ThemeSettings.parseLightsOut(
      await settings.getString(lightsOutSettingKey),
    ),
  );
  final initialLocale = parseAppLocale(
    await settings.getString(appLocaleSettingKey),
  );

  return ProviderContainer(
    overrides: [
      appPlatformProvider.overrideWithValue(platform),
      databaseProvider.overrideWith((ref) {
        ref.onDispose(db.close);
        return db;
      }),
      initialNavTabsProvider.overrideWithValue(initialTabs),
      initialThemeSettingsProvider.overrideWithValue(initialTheme),
      initialLocaleProvider.overrideWithValue(initialLocale),
      ...overrides,
    ],
  );
}

/// Mostra o app e faz a cópia local do dia, sem atrasar a abertura.
void startApp(ProviderContainer container) {
  runApp(
    UncontrolledProviderScope(container: container, child: const CadenceApp()),
  );
  unawaited(
    container
        .read(manualBackupProvider)
        .autoBackupIfDue()
        .catchError((_) => null),
  );
}

/// Licenças OFL das fontes empacotadas (aparecem em "Licenças" do app).
void _registerFontLicenses() {
  for (final (family, folder) in [('Inter', 'inter')]) {
    LicenseRegistry.addLicense(() async* {
      final text = await rootBundle.loadString('assets/fonts/$folder/OFL.txt');
      yield LicenseEntryWithLineBreaks([family], text);
    });
  }
}
