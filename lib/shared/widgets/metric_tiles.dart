import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Um número curto com o nome embaixo; [color] só quando ele pede atenção.
typedef MetricData = ({String value, String label, Color? color});

/// Números lado a lado, em quadros da mesma altura; o primeiro é um pouco mais
/// largo, porque costuma ser um tempo ("6 h 20 min").
class MetricTiles extends StatelessWidget {
  const MetricTiles(this.items, {super.key});

  final List<MetricData> items;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    final colors = context.colors;
    final number = context.type.metric;
    // A linha tem altura fixa: um tempo longo encolhe sem mudar o quadro.
    final line = MediaQuery.textScalerOf(context)
        .scale(number.fontSize! * number.height!);
    return Row(
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i > 0) SizedBox(width: space.sm),
          Expanded(
            flex: i == 0 ? 4 : 3,
            child: MergeSemantics(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: space.md,
                  vertical: space.sm + space.xxs,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHigh,
                  borderRadius: context.radius.mdAll,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: line,
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          item.value,
                          style: number.copyWith(color: item.color),
                        ),
                      ),
                    ),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelMedium!.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
