import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'tray_model.dart';

/// Desenha o ícone da barra (o sistema mostra perto de 22 px; o arquivo é
/// maior para telas densas).
class TrayIconPainter {
  TrayIconPainter(this.directory);

  static const double size = 64;

  final Directory directory;
  int _count = 0;
  File? _last;

  /// Grava o ícone e devolve o caminho. Cada desenho tem um nome novo: a
  /// barra guarda a imagem pelo nome e não perceberia a troca.
  Future<String> draw(TrayIcon icon, ColorScheme colors) async {
    final recorder = ui.PictureRecorder();
    _paint(Canvas(recorder), icon, colors);
    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    final png = data!.buffer.asUint8List();
    await directory.create(recursive: true);
    final windows = Platform.isWindows;
    final file = File(
      '${directory.path}/cadence-${_count++}.${windows ? 'ico' : 'png'}',
    );
    await file.writeAsBytes(windows ? pngToIco(png) : png, flush: true);
    // O anterior ainda pode estar sendo lido; apaga o de antes dele.
    final old = _last;
    _last = file;
    if (old != null) _remove(old);
    return file.path;
  }

  final List<File> _garbage = [];
  void _remove(File file) {
    _garbage.add(file);
    if (_garbage.length > 2) _garbage.removeAt(0).delete().ignore();
  }

  Future<void> clear() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  static void _paint(Canvas canvas, TrayIcon icon, ColorScheme colors) {
    const center = Offset(size / 2, size / 2);
    final (back, front) = switch (icon.face) {
      TrayFace.focus || TrayFace.finished => (colors.primary, colors.onPrimary),
      TrayFace.rest => (colors.tertiary, colors.onTertiary),
      TrayFace.idle ||
      TrayFace.paused => (colors.surfaceContainerHighest, colors.onSurface),
    };
    canvas.drawCircle(center, size / 2, Paint()..color = back);

    final minutes = icon.minutes;
    if (minutes == null) {
      _glyph(
        canvas,
        icon.face == TrayFace.finished
            ? AppIcons.check
            : AppIcons.pomodoroActive,
        front,
      );
      return;
    }
    const stroke = 6.0;
    final ring = Rect.fromCircle(
      center: center,
      radius: size / 2 - stroke / 2 - 1,
    );
    canvas.drawArc(
      ring,
      -math.pi / 2,
      2 * math.pi * (1 - icon.step / trayRingSteps),
      false,
      Paint()
        ..color = front
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (icon.face == TrayFace.paused) {
      _glyph(canvas, AppIcons.pause, front);
      return;
    }
    _text(
      canvas,
      '$minutes',
      trayDigits(size: minutes > 99 ? 22 : 32, color: front),
    );
  }

  static void _glyph(Canvas canvas, IconData icon, Color color) => _text(
    canvas,
    String.fromCharCode(icon.codePoint),
    trayGlyph(icon, size: size * 0.56, color: color),
  );

  static void _text(Canvas canvas, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      const Offset(size / 2, size / 2) -
          Offset(painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }
}

/// O Windows só aceita `.ico`; ele pode levar um PNG dentro.
Uint8List pngToIco(Uint8List png) {
  final header = ByteData(22)
    ..setUint16(2, 1, Endian.little) // tipo: ícone
    ..setUint16(4, 1, Endian.little) // uma imagem
    ..setUint8(6, TrayIconPainter.size.toInt())
    ..setUint8(7, TrayIconPainter.size.toInt())
    ..setUint16(10, 1, Endian.little)
    ..setUint16(12, 32, Endian.little)
    ..setUint32(14, png.length, Endian.little)
    ..setUint32(18, 22, Endian.little);
  return Uint8List.fromList([...header.buffer.asUint8List(), ...png]);
}
