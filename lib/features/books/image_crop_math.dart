import 'dart:math' as math;
import 'dart:ui';

/// Proporções rápidas disponíveis no mini editor de recorte.
enum CropAspect {
  free,
  square,
  ratio4x3,
  ratio16x9;

  double? get ratio => switch (this) {
    CropAspect.free => null,
    CropAspect.square => 1.0,
    CropAspect.ratio4x3 => 4.0 / 3.0,
    CropAspect.ratio16x9 => 16.0 / 9.0,
  };
}

/// Alça ativa durante o gesto de recorte.
enum CropHandle { none, move, topLeft, topRight, bottomLeft, bottomRight }

/// Dimensões efetivas da imagem após [quarterTurns] rotações de 90° no sentido
/// horário.
Size rotatedImageSize(int width, int height, int quarterTurns) {
  final odd = quarterTurns.abs() % 2 == 1;
  return odd
      ? Size(height.toDouble(), width.toDouble())
      : Size(width.toDouble(), height.toDouble());
}

/// Retângulo normalizado (`[0, 1] × [0, 1]`) inicial para uma imagem de
/// proporção [imageAspect] e modo de recorte [aspect].
Rect initialCropRect({
  required double imageAspect,
  required CropAspect aspect,
}) {
  final target = aspect.ratio;
  if (target == null || imageAspect <= 0) {
    return const Rect.fromLTWH(0, 0, 1, 1);
  }
  // Em coordenadas normalizadas: (w * imageAspect) / h == target => w / h == target / imageAspect.
  final normalizedRatio = target / imageAspect;
  double w;
  double h;
  if (normalizedRatio >= 1) {
    w = 1.0;
    h = (1.0 / normalizedRatio).clamp(0.1, 1.0);
  } else {
    h = 1.0;
    w = normalizedRatio.clamp(0.1, 1.0);
  }
  return Rect.fromLTWH((1.0 - w) / 2, (1.0 - h) / 2, w, h);
}

/// Aplica um arrasto normalizado ([normalizedDelta]) sobre [current] para a
/// alça [handle], respeitando os limites `[0, 1] × [0, 1]`, [minExtent] e a
/// proporção opcional [aspect].
Rect applyCropDrag({
  required Rect current,
  required CropHandle handle,
  required Offset normalizedDelta,
  required double imageAspect,
  required CropAspect aspect,
  double minExtent = 0.12,
}) {
  if (handle == CropHandle.none) return current;

  if (handle == CropHandle.move) {
    final dx = normalizedDelta.dx.clamp(-current.left, 1.0 - current.right);
    final dy = normalizedDelta.dy.clamp(-current.top, 1.0 - current.bottom);
    return current.shift(Offset(dx, dy));
  }

  var left = current.left;
  var top = current.top;
  var right = current.right;
  var bottom = current.bottom;

  switch (handle) {
    case CropHandle.topLeft:
      left = (left + normalizedDelta.dx).clamp(0.0, right - minExtent);
      top = (top + normalizedDelta.dy).clamp(0.0, bottom - minExtent);
    case CropHandle.topRight:
      right = (right + normalizedDelta.dx).clamp(left + minExtent, 1.0);
      top = (top + normalizedDelta.dy).clamp(0.0, bottom - minExtent);
    case CropHandle.bottomLeft:
      left = (left + normalizedDelta.dx).clamp(0.0, right - minExtent);
      bottom = (bottom + normalizedDelta.dy).clamp(top + minExtent, 1.0);
    case CropHandle.bottomRight:
      right = (right + normalizedDelta.dx).clamp(left + minExtent, 1.0);
      bottom = (bottom + normalizedDelta.dy).clamp(top + minExtent, 1.0);
    case CropHandle.none:
    case CropHandle.move:
      break;
  }

  final targetRatio = aspect.ratio;
  if (targetRatio == null || imageAspect <= 0) {
    return Rect.fromLTRB(left, top, right, bottom);
  }

  // Ajusta largura/altura preservando o canto oposto ancorado e a proporção.
  final normRatio = targetRatio / imageAspect;
  final anchorLeft =
      handle == CropHandle.topRight || handle == CropHandle.bottomRight;
  final anchorTop =
      handle == CropHandle.bottomLeft || handle == CropHandle.bottomRight;
  final maxW = anchorLeft ? (1.0 - current.left) : current.right;
  final maxH = anchorTop ? (1.0 - current.top) : current.bottom;

  var w = right - left;
  var h = w / normRatio;
  if (h > maxH) {
    h = maxH;
    w = h * normRatio;
  }
  if (w > maxW) {
    w = maxW;
    h = w / normRatio;
  }
  if (w < minExtent) {
    w = math.min(minExtent, maxW);
    h = w / normRatio;
  }
  if (h < minExtent) {
    h = math.min(minExtent, maxH);
    w = h * normRatio;
  }
  // Garante encaixe final nos limites.
  w = w.clamp(0.01, maxW);
  h = h.clamp(0.01, maxH);

  final finalLeft = anchorLeft ? current.left : (current.right - w);
  final finalTop = anchorTop ? current.top : (current.bottom - h);
  return Rect.fromLTWH(finalLeft, finalTop, w, h);
}

/// Converte o retângulo normalizado em coordenadas de pixel da imagem girada.
Rect pixelCropRect(Rect normalized, Size rotatedSize) {
  final left = (normalized.left * rotatedSize.width).clamp(
    0.0,
    rotatedSize.width,
  );
  final top = (normalized.top * rotatedSize.height).clamp(
    0.0,
    rotatedSize.height,
  );
  final right = (normalized.right * rotatedSize.width).clamp(
    left + 1,
    rotatedSize.width,
  );
  final bottom = (normalized.bottom * rotatedSize.height).clamp(
    top + 1,
    rotatedSize.height,
  );
  return Rect.fromLTRB(left, top, right, bottom);
}

/// Limita o lado maior da imagem recortada para manter anexos leves no sync.
Size cappedOutputSize(Size cropPixels, {double maxDimension = 1600}) {
  final w = math.max(1.0, cropPixels.width);
  final h = math.max(1.0, cropPixels.height);
  final largest = math.max(w, h);
  if (largest <= maxDimension) {
    return Size(w.roundToDouble(), h.roundToDouble());
  }
  final scale = maxDimension / largest;
  return Size(
    math.max(1.0, (w * scale).roundToDouble()),
    math.max(1.0, (h * scale).roundToDouble()),
  );
}
