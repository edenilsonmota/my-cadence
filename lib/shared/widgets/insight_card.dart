import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';

/// Card que conversa: um título, uma frase principal, outras de apoio e, se
/// houver, uma ação. "Conte mais" troca as frases. [behind]: em vermelho, para
/// o que ficou para trás.
class InsightCard extends StatelessWidget {
  const InsightCard({
    required this.title,
    required this.lines,
    this.actionLabel,
    this.onAction,
    this.onMore,
    this.behind = false,
    super.key,
  });

  final String title;

  /// A primeira é a principal.
  final List<String> lines;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onMore;
  final bool behind;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    final colors = context.colors;
    final red = context.palette.danger;
    final accent = behind ? red.strong : colors.primary;
    final button = TextButton.styleFrom(
      foregroundColor: accent,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.symmetric(horizontal: space.sm),
    );
    return Container(
      padding: EdgeInsets.fromLTRB(
        space.md,
        space.xs,
        space.xs,
        // O botão já traz o próprio respiro.
        actionLabel == null ? space.md : space.xs,
      ),
      decoration: BoxDecoration(
        color: behind ? red.tint : colors.surfaceContainerHigh,
        borderRadius: context.radius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                behind ? AppIcons.error : AppIcons.insight,
                size: AppIconSize.meta,
                color: accent,
              ),
              SizedBox(width: space.sm),
              Expanded(
                child: Text(
                  title,
                  style: context.text.labelLarge!.copyWith(color: accent),
                ),
              ),
              if (onMore != null)
                TextButton(
                  style: button,
                  onPressed: onMore,
                  child: Text(context.l10n.insightMore),
                )
              else
                // A mesma altura com ou sem o botão.
                const SizedBox(height: 40),
            ],
          ),
          AnimatedSize(
            duration: context.motion.base,
            curve: context.motion.standard,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: context.motion.slow,
              layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
              child: Semantics(
                key: ValueKey(lines.join()),
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, line) in lines.indexed)
                      Padding(
                        padding: EdgeInsets.only(
                          top: i == 0 ? 0 : space.xs,
                          right: space.sm,
                        ),
                        child: Text(
                          line,
                          style: i == 0
                              ? context.text.titleSmall!.copyWith(
                                  color: behind ? red.onTint : null,
                                )
                              : context.text.bodyMedium!.copyWith(
                                  color: behind
                                      ? red.onTint
                                      : colors.onSurfaceVariant,
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (actionLabel != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: button.copyWith(
                  // Alinha com o texto do card.
                  padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                ),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ),
        ],
      ),
    );
  }
}
