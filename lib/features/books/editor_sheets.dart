import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';

/// Ação escolhida na folha `+` (inserir ou transformar bloco, estilo Notion).
enum EditorBlockAction {
  text,
  heading1,
  heading2,
  heading3,
  subpage,
  bulletedList,
  numberedList,
  todoList,
  code,
  quote,
  table,
  image,
  divider,
}

/// Folha vertical limpa de blocos (inspirada no Notion, sem IA nem poluição).
Future<EditorBlockAction?> showInsertBlockSheet(
  BuildContext context, {
  bool allowSubpage = false,
  String? currentType,
  int? currentHeadingLevel,
}) {
  final l10n = context.l10n;
  final items = <(EditorBlockAction, IconData, String, bool)>[
    (
      EditorBlockAction.text,
      AppIcons.textFormat,
      l10n.editorBlockText,
      currentType == ParagraphBlockKeys.type,
    ),
    (
      EditorBlockAction.heading1,
      AppIcons.textFormat,
      l10n.editorBlockHeading1,
      currentType == HeadingBlockKeys.type && currentHeadingLevel == 1,
    ),
    (
      EditorBlockAction.heading2,
      AppIcons.textFormat,
      l10n.editorBlockHeading2,
      currentType == HeadingBlockKeys.type && currentHeadingLevel == 2,
    ),
    (
      EditorBlockAction.heading3,
      AppIcons.textFormat,
      l10n.editorBlockHeading3,
      currentType == HeadingBlockKeys.type && currentHeadingLevel == 3,
    ),
    if (allowSubpage)
      (
        EditorBlockAction.subpage,
        AppIcons.page,
        l10n.editorBlockSubpage,
        false,
      ),
    (
      EditorBlockAction.bulletedList,
      AppIcons.bulletList,
      l10n.editorBlockBulletedList,
      currentType == BulletedListBlockKeys.type,
    ),
    (
      EditorBlockAction.numberedList,
      AppIcons.numberList,
      l10n.editorBlockNumberedList,
      currentType == NumberedListBlockKeys.type,
    ),
    (
      EditorBlockAction.todoList,
      AppIcons.tasks,
      l10n.editorBlockTodoList,
      currentType == TodoListBlockKeys.type,
    ),
    (
      EditorBlockAction.code,
      AppIcons.code,
      l10n.editorBlockCode,
      currentType == 'code',
    ),
    (
      EditorBlockAction.quote,
      AppIcons.quote,
      l10n.editorBlockQuote,
      currentType == QuoteBlockKeys.type,
    ),
    (EditorBlockAction.table, AppIcons.table, l10n.editorBlockTable, false),
    (EditorBlockAction.image, AppIcons.image, l10n.editorBlockImage, false),
    (
      EditorBlockAction.divider,
      AppIcons.divider,
      l10n.editorBlockDivider,
      false,
    ),
  ];

  return showModalBottomSheet<EditorBlockAction>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.space.page,
                vertical: context.space.sm,
              ),
              child: Text(
                l10n.editorBlocksTitle,
                style: context.text.titleLarge,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final (action, icon, label, selected) in items)
                    ListTile(
                      leading: _BlockBadge(action: action, icon: icon),
                      title: Text(label),
                      trailing: selected ? const Icon(AppIcons.check) : null,
                      onTap: () => Navigator.of(context).pop(action),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BlockBadge extends StatelessWidget {
  const _BlockBadge({required this.action, required this.icon});

  final EditorBlockAction action;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tag = switch (action) {
      EditorBlockAction.heading1 => 'H1',
      EditorBlockAction.heading2 => 'H2',
      EditorBlockAction.heading3 => 'H3',
      _ => null,
    };
    if (tag != null) {
      return SizedBox(
        width: AppIconSize.action,
        child: Text(
          tag,
          textAlign: TextAlign.center,
          style: context.text.titleSmall,
        ),
      );
    }
    return Icon(icon, size: AppIconSize.standard);
  }
}

/// Folha compacta `Aa` para formatação inline (Negrito, Itálico, Sublinhado,
/// Tachado e Código inline).
Future<String?> showTextStyleSheet(
  BuildContext context, {
  required Set<String> activeFormats,
}) {
  final l10n = context.l10n;
  final items = <(String, IconData, String)>[
    (AppFlowyRichTextKeys.bold, AppIcons.bold, l10n.editorFormatBold),
    (AppFlowyRichTextKeys.italic, AppIcons.italic, l10n.editorFormatItalic),
    (
      AppFlowyRichTextKeys.underline,
      AppIcons.underline,
      l10n.editorFormatUnderline,
    ),
    (
      AppFlowyRichTextKeys.strikethrough,
      AppIcons.strikethrough,
      l10n.editorFormatStrike,
    ),
    (AppFlowyRichTextKeys.code, AppIcons.code, l10n.editorFormatInlineCode),
  ];

  return showModalBottomSheet<String>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.space.page,
          0,
          context.space.page,
          context.space.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.editorFormatTitle, style: context.text.titleLarge),
            SizedBox(height: context.space.md),
            Wrap(
              spacing: context.space.sm,
              runSpacing: context.space.sm,
              children: [
                for (final (key, icon, label) in items)
                  FilterChip(
                    avatar: Icon(icon, size: AppIconSize.meta),
                    label: Text(label),
                    selected: activeFormats.contains(key),
                    onSelected: (_) => Navigator.of(context).pop(key),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Escolha feita na folha de cores (cor do texto ou cor de fundo).
class EditorColorChoice {
  const EditorColorChoice({
    required this.isBackground,
    required this.paletteKey,
    required this.label,
  });

  final bool isBackground;

  /// `null` limpa a cor (volta para o padrão).
  final PaletteKey? paletteKey;
  final String label;

  /// Converte para string hex `'0xAARRGGBB'` aceita pelo AppFlowy Editor.
  String? toHex(AppPalette palette) {
    final key = paletteKey;
    if (key == null) return null;
    final tone = palette.byName(key.name);
    final color = isBackground ? tone.tint : tone.strong;
    final argb = color.toARGB32().toRadixString(16).padLeft(8, '0');
    return '0x$argb';
  }
}

/// Folha de cores estilo Notion: Usada por último, Cor do texto e Cor de fundo.
Future<EditorColorChoice?> showColorPickerSheet(
  BuildContext context, {
  EditorColorChoice? lastUsed,
}) {
  final l10n = context.l10n;
  final palette = context.palette;
  final colors = context.colors;
  final space = context.space;

  Widget textSwatch(PaletteKey? key) {
    final fg = key == null ? colors.onSurface : palette.byName(key.name).strong;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(context.radius.sm),
      ),
      child: Text('A', style: context.text.titleSmall?.copyWith(color: fg)),
    );
  }

  Widget bgSwatch(PaletteKey? key) {
    final bg = key == null ? colors.surface : palette.byName(key.name).tint;
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(context.radius.sm),
      ),
    );
  }

  return showModalBottomSheet<EditorColorChoice>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: space.page,
                vertical: space.sm,
              ),
              child: Text(
                l10n.editorColorTitle,
                style: context.text.titleLarge,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (lastUsed != null) ...[
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        space.page,
                        space.sm,
                        space.page,
                        space.xs,
                      ),
                      child: Text(
                        l10n.editorColorLastUsed,
                        style: context.text.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    ListTile(
                      leading: lastUsed.isBackground
                          ? bgSwatch(lastUsed.paletteKey)
                          : textSwatch(lastUsed.paletteKey),
                      title: Text(lastUsed.label),
                      onTap: () => Navigator.of(context).pop(lastUsed),
                    ),
                  ],
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      space.page,
                      space.md,
                      space.page,
                      space.xs,
                    ),
                    child: Text(
                      l10n.editorColorText,
                      style: context.text.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: textSwatch(null),
                    title: Text(l10n.editorColorDefaultText),
                    onTap: () => Navigator.of(context).pop(
                      EditorColorChoice(
                        isBackground: false,
                        paletteKey: null,
                        label: l10n.editorColorDefaultText,
                      ),
                    ),
                  ),
                  for (final key in PaletteKey.values)
                    ListTile(
                      leading: textSwatch(key),
                      title: Text(key.label),
                      onTap: () => Navigator.of(context).pop(
                        EditorColorChoice(
                          isBackground: false,
                          paletteKey: key,
                          label: key.label,
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      space.page,
                      space.md,
                      space.page,
                      space.xs,
                    ),
                    child: Text(
                      l10n.editorColorBackground,
                      style: context.text.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: bgSwatch(null),
                    title: Text(l10n.editorColorDefaultBg),
                    onTap: () => Navigator.of(context).pop(
                      EditorColorChoice(
                        isBackground: true,
                        paletteKey: null,
                        label: l10n.editorColorDefaultBg,
                      ),
                    ),
                  ),
                  for (final key in PaletteKey.values)
                    ListTile(
                      leading: bgSwatch(key),
                      title: Text(key.label),
                      onTap: () => Navigator.of(context).pop(
                        EditorColorChoice(
                          isBackground: true,
                          paletteKey: key,
                          label: key.label,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
