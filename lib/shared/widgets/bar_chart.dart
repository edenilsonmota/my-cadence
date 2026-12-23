import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Uma barra: valor, rótulo embaixo e o texto lido em voz alta.
typedef BarData = ({double value, String label, String semantics});

/// Barras arredondadas sem eixos, com uma linha de meta opcional. Tocar numa
/// barra a escolhe ([onSelect]); as que não chegam à meta ficam mais escuras.
class SimpleBarChart extends StatelessWidget {
  const SimpleBarChart({
    required this.bars,
    required this.selected,
    required this.onSelect,
    this.goal,
    this.height = 160,
    super.key,
  });

  final List<BarData> bars;

  /// Barra escolhida (as outras ficam apagadas) ou `null`.
  final int? selected;
  final ValueChanged<int> onSelect;
  final double? goal;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    final goal = this.goal;
    final low = Color.lerp(colors.primary, colors.surface, 0.45)!;
    final top = math.max(
      bars.fold<double>(0, (m, b) => math.max(m, b.value)),
      goal ?? 0,
    );
    double heightOf(double v) => top == 0 ? 0 : v / top * (height - 8);

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Stack(
            children: [
              if (goal != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: heightOf(goal),
                  height: 2,
                  child: CustomPaint(
                    painter: _DashedLine(colors.onSurfaceVariant),
                  ),
                ),
              Row(
                children: [
                  for (final (i, bar) in bars.indexed) ...[
                    if (i > 0) SizedBox(width: space.sm),
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == selected,
                        label: bar.semantics,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelect(i),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: context.motion.base,
                              curve: context.motion.enter,
                              height: math.max(4, heightOf(bar.value)),
                              decoration: BoxDecoration(
                                color: bar.value == 0
                                    ? colors.surfaceContainerHigh
                                    : (goal == null || bar.value >= goal
                                              ? colors.primary
                                              : low)
                                          .withValues(
                                            alpha:
                                                selected == null ||
                                                    selected == i
                                                ? 1
                                                : 0.4,
                                          ),
                                borderRadius: bar.value == 0
                                    ? context.radius.xsAll
                                    : context.radius.smAll,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: space.sm),
        Row(
          children: [
            for (final (i, bar) in bars.indexed) ...[
              if (i > 0) SizedBox(width: space.sm),
              Expanded(
                child: ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      bar.label,
                      style: context.text.labelMedium!.copyWith(
                        color: i == selected
                            ? colors.onSurface
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _DashedLine extends CustomPainter {
  _DashedLine(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = size.height;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 5, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLine old) => old.color != color;
}
