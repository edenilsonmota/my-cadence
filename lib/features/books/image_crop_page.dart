import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import 'image_crop_math.dart';

/// Resultado do mini editor de recorte: bytes prontos para salvar e se houve
/// recorte/rotação (quando `cropped == false`, preserva os bytes/extensão originais).
typedef ImageCropResult = ({Uint8List bytes, bool cropped});

/// Abre o mini editor puro Flutter para recortar/girar a imagem antes de
/// inseri-la no book. Devolve `null` se o usuário cancelar.
Future<ImageCropResult?> showImageCropPage(
  BuildContext context, {
  required Uint8List bytes,
}) {
  return Navigator.of(context, rootNavigator: true).push<ImageCropResult>(
    MaterialPageRoute<ImageCropResult>(
      fullscreenDialog: true,
      builder: (_) => ImageCropPage(bytes: bytes),
    ),
  );
}

/// Tela minimalista para recortar e girar uma imagem usando apenas `dart:ui`
/// (sem plugins nativos extras).
class ImageCropPage extends StatefulWidget {
  const ImageCropPage({required this.bytes, super.key});

  final Uint8List bytes;

  @override
  State<ImageCropPage> createState() => _ImageCropPageState();
}

class _ImageCropPageState extends State<ImageCropPage> {
  ui.Image? _image;
  bool _decodeError = false;
  bool _saving = false;
  int _quarterTurns = 0;
  CropAspect _aspect = CropAspect.free;
  Rect _crop = const Rect.fromLTWH(0, 0, 1, 1);
  CropHandle _activeHandle = CropHandle.none;

  @override
  void initState() {
    super.initState();
    unawaited(_decode());
  }

  Future<void> _decode() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() {
        _image = frame.image;
        _crop = initialCropRect(imageAspect: _imageAspect, aspect: _aspect);
      });
    } on Object {
      if (mounted) setState(() => _decodeError = true);
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Size get _rotatedSize {
    final img = _image;
    if (img == null) return const Size(1, 1);
    return rotatedImageSize(img.width, img.height, _quarterTurns);
  }

  double get _imageAspect {
    final size = _rotatedSize;
    return size.height == 0 ? 1.0 : size.width / size.height;
  }

  void _selectAspect(CropAspect aspect) {
    setState(() {
      _aspect = aspect;
      _crop = initialCropRect(imageAspect: _imageAspect, aspect: aspect);
    });
  }

  void _rotate90() {
    setState(() {
      _quarterTurns = (_quarterTurns + 1) % 4;
      _crop = initialCropRect(imageAspect: _imageAspect, aspect: _aspect);
    });
  }

  Rect _computeImageBounds(Size stage) {
    final rotated = _rotatedSize;
    final fitted = applyBoxFit(BoxFit.contain, rotated, stage);
    final dst = fitted.destination;
    return Rect.fromLTWH(
      (stage.width - dst.width) / 2,
      (stage.height - dst.height) / 2,
      dst.width,
      dst.height,
    );
  }

  CropHandle _hitTestHandle(Offset local, Rect cropRect) {
    const touchRadius = 32.0;
    final corners = [
      (CropHandle.topLeft, cropRect.topLeft),
      (CropHandle.topRight, cropRect.topRight),
      (CropHandle.bottomLeft, cropRect.bottomLeft),
      (CropHandle.bottomRight, cropRect.bottomRight),
    ];
    CropHandle best = CropHandle.none;
    var bestDist = touchRadius;
    for (final (handle, point) in corners) {
      final dist = (local - point).distance;
      if (dist <= bestDist) {
        bestDist = dist;
        best = handle;
      }
    }
    if (best != CropHandle.none) return best;
    if (cropRect.contains(local)) return CropHandle.move;
    return CropHandle.none;
  }

  Future<void> _applyCrop() async {
    final img = _image;
    if (img == null || _saving) return;
    final isUnchanged =
        _quarterTurns == 0 &&
        _crop.left <= 0.001 &&
        _crop.top <= 0.001 &&
        _crop.right >= 0.999 &&
        _crop.bottom >= 0.999;
    if (isUnchanged) {
      Navigator.of(context).pop((bytes: widget.bytes, cropped: false));
      return;
    }

    setState(() => _saving = true);
    ui.Image? rendered;
    try {
      final rotated = _rotatedSize;
      final pixelCrop = pixelCropRect(_crop, rotated);
      final outSize = cappedOutputSize(pixelCrop.size);
      final outW = math.max(1, outSize.width.round());
      final outH = math.max(1, outSize.height.round());

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.scale(outW / pixelCrop.width, outH / pixelCrop.height);
      canvas.translate(-pixelCrop.left, -pixelCrop.top);

      switch (_quarterTurns % 4) {
        case 1:
          canvas.translate(img.height.toDouble(), 0);
          canvas.rotate(math.pi / 2);
        case 2:
          canvas.translate(img.width.toDouble(), img.height.toDouble());
          canvas.rotate(math.pi);
        case 3:
          canvas.translate(0, img.width.toDouble());
          canvas.rotate(-math.pi / 2);
      }

      canvas.drawImage(
        img,
        Offset.zero,
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      rendered = await picture.toImage(outW, outH);
      picture.dispose();
      final byteData = await rendered.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (!mounted) return;
      if (byteData == null) {
        Navigator.of(context).pop((bytes: widget.bytes, cropped: false));
        return;
      }
      Navigator.of(context)
          .pop((bytes: byteData.buffer.asUint8List(), cropped: true));
    } finally {
      rendered?.dispose();
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final space = context.space;
    final img = _image;

    return Scaffold(
      backgroundColor: colors.scrim,
      appBar: AppBar(
        title: Text(l10n.editorImageCropTitle),
        actions: [
          IconButton(
            tooltip: l10n.editorImageCropRotate,
            icon: const Icon(AppIcons.rotateCw),
            onPressed: img == null || _saving ? null : _rotate90,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _decodeError
                ? Center(
                    child: Text(
                      l10n.editorImageUnavailable,
                      style: context.text.bodyMedium?.copyWith(
                        color: colors.onInverseSurface,
                      ),
                    ),
                  )
                : img == null
                ? const Center(child: CircularProgressIndicator())
                : Padding(
                    padding: EdgeInsets.all(space.page),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final stage = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        final imageBounds = _computeImageBounds(stage);
                        final cropInStage = Rect.fromLTWH(
                          imageBounds.left + _crop.left * imageBounds.width,
                          imageBounds.top + _crop.top * imageBounds.height,
                          _crop.width * imageBounds.width,
                          _crop.height * imageBounds.height,
                        );
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (details) {
                            _activeHandle = _hitTestHandle(
                              details.localPosition,
                              cropInStage,
                            );
                          },
                          onPanUpdate: (details) {
                            if (_activeHandle == CropHandle.none ||
                                imageBounds.width <= 0 ||
                                imageBounds.height <= 0) {
                              return;
                            }
                            final normDelta = Offset(
                              details.delta.dx / imageBounds.width,
                              details.delta.dy / imageBounds.height,
                            );
                            setState(() {
                              _crop = applyCropDrag(
                                current: _crop,
                                handle: _activeHandle,
                                normalizedDelta: normDelta,
                                imageAspect: _imageAspect,
                                aspect: _aspect,
                              );
                            });
                          },
                          onPanEnd: (_) => _activeHandle = CropHandle.none,
                          child: Stack(
                            children: [
                              Positioned.fromRect(
                                rect: imageBounds,
                                child: RotatedBox(
                                  quarterTurns: _quarterTurns,
                                  child: RawImage(image: img, fit: BoxFit.fill),
                                ),
                              ),
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _CropOverlayPainter(
                                    cropRect: cropInStage,
                                    scrimColor: colors.scrim.withValues(
                                      alpha: 0.58,
                                    ),
                                    frameColor: colors.onInverseSurface,
                                    gridColor: colors.onInverseSurface
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
          Material(
            color: colors.surfaceContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  space.page,
                  space.sm,
                  space.page,
                  space.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (aspect, label) in [
                            (CropAspect.free, l10n.editorImageCropFree),
                            (CropAspect.square, '1:1'),
                            (CropAspect.ratio4x3, '4:3'),
                            (CropAspect.ratio16x9, '16:9'),
                          ]) ...[
                            ChoiceChip(
                              label: Text(label),
                              selected: _aspect == aspect,
                              onSelected: img == null || _saving
                                  ? null
                                  : (_) => _selectAspect(aspect),
                            ),
                            SizedBox(width: space.sm),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: space.md),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(
                                    context,
                                  ).pop((bytes: widget.bytes, cropped: false)),
                            child: Text(l10n.editorImageInsertFull),
                          ),
                        ),
                        SizedBox(width: space.sm),
                        Expanded(
                          child: FilledButton(
                            onPressed: img == null || _saving
                                ? null
                                : () => unawaited(_applyCrop()),
                            child: _saving
                                ? const SizedBox(
                                    width: AppIconSize.meta,
                                    height: AppIconSize.meta,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.editorImageCropApply),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CropOverlayPainter extends CustomPainter {
  const _CropOverlayPainter({
    required this.cropRect,
    required this.scrimColor,
    required this.frameColor,
    required this.gridColor,
  });

  final Rect cropRect;
  final Color scrimColor;
  final Color frameColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    final mask = Path.combine(
      PathOperation.difference,
      Path()..addRect(full),
      Path()..addRect(cropRect),
    );
    canvas.drawPath(mask, Paint()..color = scrimColor);

    // Linhas guia (regra dos terços).
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final thirdW = cropRect.width / 3;
    final thirdH = cropRect.height / 3;
    for (var i = 1; i <= 2; i++) {
      final x = cropRect.left + thirdW * i;
      canvas.drawLine(
        Offset(x, cropRect.top),
        Offset(x, cropRect.bottom),
        gridPaint,
      );
      final y = cropRect.top + thirdH * i;
      canvas.drawLine(
        Offset(cropRect.left, y),
        Offset(cropRect.right, y),
        gridPaint,
      );
    }

    // Moldura principal.
    final borderPaint = Paint()
      ..color = frameColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(cropRect, borderPaint);

    // Cantos em L para indicar arrasto.
    final handlePaint = Paint()
      ..color = frameColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final arm = math.min(20.0, math.min(cropRect.width, cropRect.height) / 3);
    void drawCorner(Offset origin, double dx, double dy) {
      canvas.drawLine(origin, origin.translate(dx, 0), handlePaint);
      canvas.drawLine(origin, origin.translate(0, dy), handlePaint);
    }

    drawCorner(cropRect.topLeft, arm, arm);
    drawCorner(cropRect.topRight, -arm, arm);
    drawCorner(cropRect.bottomLeft, arm, -arm);
    drawCorner(cropRect.bottomRight, -arm, -arm);
  }

  @override
  bool shouldRepaint(covariant _CropOverlayPainter oldDelegate) =>
      oldDelegate.cropRect != cropRect ||
      oldDelegate.scrimColor != scrimColor ||
      oldDelegate.frameColor != frameColor;
}
