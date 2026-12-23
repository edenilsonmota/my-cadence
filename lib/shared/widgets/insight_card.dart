import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';

/// Card que conversa: um título, uma frase principal, outras de apoio e, se
/// houver, uma ação. "Conte mais" troca as frases.
class InsightCard extends StatelessWidget {
  const InsightCard({
    required this.title,
    required this.lines,
    this.actionLabel,
    this.onAction,
    this.onMore,
    super.key,
  });

  final String title;

  /// A primeira é a principal.
  final List<String> lines;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    final colors = context.colors;
    return Container(
      padding: EdgeInsets.all(space.lg),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: context.radius.xlAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.insight,
                size: AppIconSize.standard,
                color: colors.primary,
              ),
              SizedBox(width: space.sm),
              Expanded(
                child: Text(
                  title,
                  style: context.text.titleSmall!.copyWith(
                    color: colors.primary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: space.md),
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
                        padding: EdgeInsets.only(top: i == 0 ? 0 : space.sm),
                        child: Text(
                          line,
                          style: i == 0
                              ? context.text.titleMedium
                              : context.text.bodyLarge!.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (actionLabel != null || onMore != null) ...[
            SizedBox(height: space.md),
            Wrap(
              spacing: space.sm,
              runSpacing: space.xs,
              children: [
                if (actionLabel != null)
                  FilledButton(onPressed: onAction, child: Text(actionLabel!)),
                if (onMore != null)
                  TextButton(
                    // Sozinho, alinha com o texto do card.
                    style: actionLabel == null
                        ? TextButton.styleFrom(padding: EdgeInsets.zero)
                        : null,
                    onPressed: onMore,
                    child: Text(context.l10n.insightMore),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
