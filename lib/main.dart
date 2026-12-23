import 'dart:io' show Platform;

import 'desktop/desktop_main.dart';
import 'mobile/mobile_main.dart';

/// Um projeto, dois aplicativos: o do celular (`lib/mobile/`) e o do
/// computador (`lib/desktop/`), sobre o mesmo código comum.
Future<void> main() =>
    Platform.isAndroid || Platform.isIOS ? runMobile() : runDesktop();
