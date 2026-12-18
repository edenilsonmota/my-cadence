import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import 'block_drag_reorder.dart';

/// Chaves do bloco de código (compatível com `CodeBlockNodeParser` do Markdown).
abstract final class CadenceCodeBlockKeys {
  static const String type = 'code';
  static const String language = 'language';
}

const List<String> kCodeLanguages = [
  'Plain Text',
  'Dart',
  'Java',
  'JavaScript',
  'TypeScript',
  'PHP',
  'Python',
  'SQL',
  'Bash',
  'JSON',
  'HTML',
  'CSS',
  'YAML',
];

/// Cria um nó `code` editável compatível com o exportador Markdown.
Node codeBlockNode({String text = '', String language = 'Plain Text'}) => Node(
  type: CadenceCodeBlockKeys.type,
  attributes: {
    CadenceCodeBlockKeys.language: language,
    blockComponentDelta: (Delta()..insert(text)).toJson(),
  },
);

/// Pressionar Enter dentro de um bloco `code` insere quebra de linha interna;
/// dois Enters seguidos no fim do bloco saem para um parágrafo abaixo.
final CharacterShortcutEvent insertNewLineInCodeBlock = CharacterShortcutEvent(
  key: 'cadence_newline_in_code_block',
  character: '\n',
  handler: (editorState) async {
    final selection = editorState.selection;
    if (selection == null || !selection.isCollapsed) return false;
    final node = editorState.getNodeAtPath(selection.end.path);
    if (node == null || node.type != CadenceCodeBlockKeys.type) return false;
    final delta = node.delta;
    if (delta == null) return false;

    final plain = delta.toPlainText();
    final offset = selection.end.offset;
    // Dois Enters seguidos no fim do bloco saem para um parágrafo comum.
    if (offset == plain.length && plain.endsWith('\n')) {
      final tx = editorState.transaction
        ..deleteText(node, offset - 1, 1)
        ..insertNode(node.path.next, paragraphNode())
        ..afterSelection = Selection.collapsed(Position(path: node.path.next));
      await editorState.apply(tx, skipHistoryDebounce: true);
      return true;
    }

    final tx = editorState.transaction
      ..insertText(node, offset, '\n')
      ..afterSelection = Selection.collapsed(
        Position(path: node.path, offset: offset + 1),
      );
    await editorState.apply(tx);
    return true;
  },
);

/// Bloco de código com seletor de linguagem e botão copiar (estilo Notion).
class CadenceCodeBlockComponentBuilder extends BlockComponentBuilder {
  CadenceCodeBlockComponentBuilder({
    required this.editorState,
    this.dragController,
    super.configuration,
  });

  final EditorState editorState;
  final BlockDragController? dragController;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _CadenceCodeBlockWidget(
      key: node.key,
      node: node,
      editorState: editorState,
      dragController: dragController,
      configuration: configuration,
    );
  }

  @override
  BlockComponentValidate get validate =>
      (node) => node.delta != null;
}

class _CadenceCodeBlockWidget extends BlockComponentStatefulWidget {
  const _CadenceCodeBlockWidget({
    super.key,
    required super.node,
    required this.editorState,
    this.dragController,
    super.configuration = const BlockComponentConfiguration(),
  });

  final EditorState editorState;
  final BlockDragController? dragController;

  @override
  State<_CadenceCodeBlockWidget> createState() =>
      _CadenceCodeBlockWidgetState();
}

class _CadenceCodeBlockWidgetState extends State<_CadenceCodeBlockWidget>
    with
        SelectableMixin,
        DefaultSelectableMixin,
        BlockComponentConfigurable,
        BlockComponentTextDirectionMixin {
  @override
  final forwardKey = GlobalKey(debugLabel: 'cadence_code_rich_text');

  @override
  GlobalKey<State<StatefulWidget>> get containerKey => widget.node.key;

  @override
  GlobalKey<State<StatefulWidget>> get blockComponentKey => _boxKey;

  final _boxKey = GlobalKey(debugLabel: CadenceCodeBlockKeys.type);

  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  @override
  EditorState get editorState => widget.editorState;

  void _onNodeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    node.addListener(_onNodeChanged);
  }

  @override
  void didUpdateWidget(covariant _CadenceCodeBlockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node) {
      oldWidget.node.removeListener(_onNodeChanged);
      widget.node.addListener(_onNodeChanged);
    }
  }

  @override
  void dispose() {
    node.removeListener(_onNodeChanged);
    super.dispose();
  }

  Future<void> _pickLanguage() async {
    final current =
        (node.attributes[CadenceCodeBlockKeys.language] as String?) ??
        'Plain Text';
    final picked = await showModalBottomSheet<String>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.6,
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
                  context.l10n.editorCodeLanguage,
                  style: context.text.titleLarge,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final lang in kCodeLanguages)
                      ListTile(
                        title: Text(lang),
                        trailing: lang == current
                            ? const Icon(AppIcons.check)
                            : null,
                        onTap: () => Navigator.of(context).pop(lang),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || picked == current || node.parent == null) return;
    final tx = widget.editorState.transaction
      ..updateNode(node, {CadenceCodeBlockKeys.language: picked});
    await widget.editorState.apply(tx, skipHistoryDebounce: true);
  }

  Future<void> _copyCode() async {
    final text = node.delta?.toPlainText() ?? '';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.editorCodeCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    final radius = BorderRadius.circular(context.radius.md);
    final language =
        (node.attributes[CadenceCodeBlockKeys.language] as String?) ??
        'Plain Text';
    final codeStyle = context.type.code.copyWith(color: colors.onSurface);

    final child = Padding(
      key: _boxKey,
      padding: EdgeInsets.symmetric(vertical: space.sm),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: radius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(space.sm, space.xs, space.xs, 0),
              child: Row(
                children: [
                  BlockDragHandle(
                    node: node,
                    controller: widget.dragController,
                    label: context.l10n.editorBlockCode,
                    tooltip: context.l10n.editorDragToMove,
                  ),
                  const Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(context.radius.sm),
                    onTap: _pickLanguage,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: space.sm,
                        vertical: space.xs,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            language,
                            style: context.text.labelMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(width: space.xs),
                          Icon(
                            AppIcons.dropdown,
                            size: AppIconSize.meta,
                            color: colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.actionCopy,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      AppIcons.copy,
                      size: AppIconSize.meta,
                      color: colors.onSurfaceVariant,
                    ),
                    onPressed: _copyCode,
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(space.md, 0, space.md, space.md),
              child: AppFlowyRichText(
                key: forwardKey,
                delegate: this,
                node: node,
                editorState: widget.editorState,
                placeholderText: (node.delta?.isEmpty ?? true)
                    ? context.l10n.editorCodePlaceholder
                    : ' ',
                textSpanDecorator: (textSpan) =>
                    textSpan.updateTextStyle(codeStyle),
                placeholderTextSpanDecorator: (textSpan) =>
                    textSpan.updateTextStyle(
                      codeStyle.copyWith(
                        color: colors.onSurfaceVariant.withValues(alpha: 0.6),
                      ),
                    ),
                textDirection: calculateTextDirection(
                  layoutDirection: Directionality.maybeOf(context),
                ),
                cursorColor: widget.editorState.editorStyle.cursorColor,
                selectionColor: widget.editorState.editorStyle.selectionColor,
              ),
            ),
          ],
        ),
      ),
    );

    return BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: widget.editorState.selectionNotifier,
      remoteSelection: widget.editorState.remoteSelections,
      blockColor: widget.editorState.editorStyle.selectionColor,
      supportTypes: const [BlockSelectionType.block],
      child: child,
    );
  }
}
