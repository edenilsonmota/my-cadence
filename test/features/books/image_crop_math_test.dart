import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/features/books/image_crop_math.dart';

void main() {
  test('rotatedImageSize troca largura e altura em giros ímpares', () {
    expect(rotatedImageSize(800, 600, 0), const Size(800, 600));
    expect(rotatedImageSize(800, 600, 1), const Size(600, 800));
    expect(rotatedImageSize(800, 600, 2), const Size(800, 600));
    expect(rotatedImageSize(800, 600, 3), const Size(600, 800));
  });

  test('initialCropRect centraliza a proporção escolhida', () {
    final free = initialCropRect(imageAspect: 2.0, aspect: CropAspect.free);
    expect(free, const Rect.fromLTWH(0, 0, 1, 1));

    // Imagem 2:1 com recorte 1:1 -> largura normalizada 0.5, altura 1.0, centrada.
    final sq = initialCropRect(imageAspect: 2.0, aspect: CropAspect.square);
    expect(sq.width, closeTo(0.5, 1e-6));
    expect(sq.height, closeTo(1.0, 1e-6));
    expect(sq.left, closeTo(0.25, 1e-6));

    // Imagem 1:2 com recorte 16:9 -> largura 1.0, altura = 0.5 / (16/9).
    final wide = initialCropRect(
      imageAspect: 0.5,
      aspect: CropAspect.ratio16x9,
    );
    expect(wide.width, closeTo(1.0, 1e-6));
    expect((wide.width * 0.5) / wide.height, closeTo(16 / 9, 1e-4));
  });

  test('applyCropDrag move sem sair dos limites e redimensiona livre', () {
    const start = Rect.fromLTWH(0.2, 0.2, 0.5, 0.5);
    final moved = applyCropDrag(
      current: start,
      handle: CropHandle.move,
      normalizedDelta: const Offset(0.6, -0.5),
      imageAspect: 1.0,
      aspect: CropAspect.free,
    );
    expect(moved.left, closeTo(0.5, 1e-6));
    expect(moved.top, closeTo(0.0, 1e-6));
    expect(moved.right, closeTo(1.0, 1e-6));
    expect(moved.bottom, closeTo(0.5, 1e-6));

    // Encolhe canto inferior direito respeitando minExtent.
    final shrunk = applyCropDrag(
      current: start,
      handle: CropHandle.bottomRight,
      normalizedDelta: const Offset(-0.9, -0.9),
      imageAspect: 1.0,
      aspect: CropAspect.free,
      minExtent: 0.15,
    );
    expect(shrunk.width, closeTo(0.15, 1e-6));
    expect(shrunk.height, closeTo(0.15, 1e-6));
  });

  test('applyCropDrag mantém proporção travada 1:1 ao arrastar canto', () {
    const start = Rect.fromLTWH(0.25, 0.0, 0.5, 1.0); // 1:1 numa imagem 2:1
    final resized = applyCropDrag(
      current: start,
      handle: CropHandle.bottomRight,
      normalizedDelta: const Offset(-0.1, 0.0),
      imageAspect: 2.0,
      aspect: CropAspect.square,
    );
    expect((resized.width * 2.0) / resized.height, closeTo(1.0, 1e-4));
    expect(resized.left, closeTo(0.25, 1e-6));
    expect(resized.top, closeTo(0.0, 1e-6));
  });

  test('pixelCropRect e cappedOutputSize limitam lado máximo', () {
    final px = pixelCropRect(
      const Rect.fromLTWH(0.25, 0.5, 0.5, 0.5),
      const Size(4000, 2000),
    );
    expect(px, const Rect.fromLTWH(1000, 1000, 2000, 1000));

    final capped = cappedOutputSize(px.size, maxDimension: 1600);
    expect(capped, const Size(1600, 800));

    final small = cappedOutputSize(const Size(400, 300), maxDimension: 1600);
    expect(small, const Size(400, 300));
  });
}
