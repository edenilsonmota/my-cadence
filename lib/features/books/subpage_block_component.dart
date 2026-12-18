import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../shared/widgets/book_icon_widget.dart';
import 'block_drag_reorder.dart';
import 'book_actions.dart';
import 'books_providers.dart';

/// Chaves do bloco `subpage` (subpágina posicionada exatamente onde o usuário
/// adicionou no corpo do book ou página, estilo Notion).
abstract final class SubpageBlockKeys {
  static const String type = 'subpage';
  static const String pageId = 'pageId';
}

/// Cria um nó `subpage` referenciando [pageId].
Node subpageNode({required String pageId}) => Node(
  type: SubpageBlockKeys.type,
  attributes: {SubpageBlockKeys.pageId: pageId},
);

/// IDs de todas as subpáginas já posicionadas em blocos `subpage` no [document].
Set<String> extractEmbeddedSubpageIds(Document document) => {
  for (final node in document.root.children)
    if (node.type == SubpageBlockKeys.type)
      if (node.attributes[SubpageBlockKeys.pageId] case final String id
          when id.isNotEmpty)
        id,
};

/// Parser Markdown para blocos `subpage` (evita erro na exportação `.md`).
class SubpageNodeParser extends NodeParser {
  const SubpageNodeParser();

  @override
  String get id => SubpageBlockKeys.type;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) => '';
}

/// Construtor de bloco de subpágina inline com ícone/emoji vivo, título
/// sublinhado clicável, arrasto com linha guia e menu `⋮`.
class CadenceSubpageBlockComponentBuilder extends BlockComponentBuilder {
  CadenceSubpageBlockComponentBuilder({
    required this.editorState,
    required this.bookColor,
    this.dragController,
    super.configuration,
  });

  final EditorState editorState;
  final Color bookColor;
  final BlockDragController? dragController;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _CadenceSubpageBlockWidget(
      key: node.key,
      node: node,
      editorState: editorState,
      bookColor: bookColor,
      dragController: dragController,
      configuration: configuration,
    );
  }

  @override
  BlockComponentValidate get validate =>
      (node) => (node.attributes[SubpageBlockKeys.pageId] as String?) != null;
}

class _CadenceSubpageBlockWidget extends BlockComponentStatefulWidget {
  const _CadenceSubpageBlockWidget({
    super.key,
    required super.node,
    required this.editorState,
    required this.bookColor,
    this.dragController,
    super.configuration = const BlockComponentConfiguration(),
  });

  final EditorState editorState;
  final Color bookColor;
  final BlockDragController? dragController;

  @override
  State<_CadenceSubpageBlockWidget> createState() =>
      _CadenceSubpageBlockWidgetState();
}

class _CadenceSubpageBlockWidgetState extends State<_CadenceSubpageBlockWidget>
    with SelectableMixin, BlockComponentConfigurable {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  final _rowKey = GlobalKey();

  void _deleteBlock() {
    if (widget.editorState.undoManager.undoStack.isNonEmpty) {
      widget.editorState.undoManager.undoStack.last.seal();
    }
    final path = node.path;
    final tx = widget.editorState.transaction;
    if (widget.editorState.document.root.children.length <= 1) {
      tx
        ..insertNode(path.next, paragraphNode())
        ..deleteNode(node)
        ..afterSelection = Selection.collapsed(Position(path: path));
    } else {
      final target = path.first > 0 ? path.previous : path;
      tx
        ..deleteNode(node)
        ..afterSelection = Selection.collapsed(Position(path: target));
    }
    widget.editorState.apply(tx, skipHistoryDebounce: true);
  }

  @override
  Widget build(BuildContext context) {
    final pageId = (node.attributes[SubpageBlockKeys.pageId] as String?) ?? '';
    return BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: widget.editorState.selectionNotifier,
      remoteSelection: widget.editorState.remoteSelections,
      blockColor: widget.editorState.editorStyle.selectionColor,
      supportTypes: const [BlockSelectionType.block],
      child: _SubpageBlockRow(
        rowKey: _rowKey,
        node: node,
        pageId: pageId,
        editorState: widget.editorState,
        bookColor: widget.bookColor,
        dragController: widget.dragController,
        onDeleteBlock: _deleteBlock,
      ),
    );
  }

  RenderBox? get _renderBox => context.findRenderObject() as RenderBox?;

  @override
  Position start() => Position(path: node.path);

  @override
  Position end() => Position(path: node.path, offset: 1);

  @override
  Position getPositionInOffset(Offset start) => end();

  @override
  List<Rect> getRectsInSelection(
    Selection selection, {
    bool shiftWithBaseOffset = false,
  }) {
    final parentBox = _renderBox;
    final box = _rowKey.currentContext?.findRenderObject();
    if (parentBox != null && box is RenderBox) {
      return [box.localToGlobal(Offset.zero, ancestor: parentBox) & box.size];
    }
    return parentBox == null ? const [] : [Offset.zero & parentBox.size];
  }

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) {
    final box = _rowKey.currentContext?.findRenderObject();
    if (box is RenderBox) return Offset.zero & box.size;
    return Rect.zero;
  }

  @override
  Rect? getCursorRectInPosition(
    Position position, {
    bool shiftWithBaseOffset = false,
  }) => null;

  @override
  Selection getSelectionInRange(Offset start, Offset end) =>
      Selection.single(path: node.path, startOffset: 0, endOffset: 1);

  @override
  Offset localToGlobal(Offset offset, {bool shiftWithBaseOffset = false}) =>
      _renderBox?.localToGlobal(offset) ?? Offset.zero;
}

class _SubpageBlockRow extends ConsumerWidget {
  const _SubpageBlockRow({
    required this.rowKey,
    required this.node,
    required this.pageId,
    required this.editorState,
    required this.bookColor,
    required this.dragController,
    required this.onDeleteBlock,
  });

  final GlobalKey rowKey;
  final Node node;
  final String pageId;
  final EditorState editorState;
  final Color bookColor;
  final BlockDragController? dragController;
  final VoidCallback onDeleteBlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(pageProvider(pageId)).value;
    if (page == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final colors = context.colors;
    final space = context.space;
    final count = editorState.document.root.children.length;
    final idx = node.path.length == 1 ? node.path.first : -1;

    return Padding(
      key: rowKey,
      padding: EdgeInsets.symmetric(vertical: space.xs),
      child: Material(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(context.radius.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(Routes.page(page.id)),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              space.xs,
              space.xs,
              space.xs,
              space.xs,
            ),
            child: Row(
              children: [
                BlockDragHandle(
                  node: node,
                  controller: dragController,
                  label: page.title,
                  tooltip: l10n.editorDragToMove,
                ),
                BookIconWidget(
                  iconKey: page.iconKey,
                  fallback: AppIcons.page,
                  size: AppIconSize.standard,
                  color: bookColor,
                ),
                SizedBox(width: space.sm),
                Expanded(
                  child: Text(
                    page.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyLarge?.copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: colors.outline,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: l10n.pageOptions,
                  icon: Icon(
                    AppIcons.more,
                    size: AppIconSize.standard,
                    color: colors.onSurfaceVariant,
                  ),
                  padding: EdgeInsets.zero,
                  onSelected: (v) async {
                    switch (v) {
                      case 'sub':
                        await createPageFlow(
                          context,
                          ref,
                          notebookId: page.notebookId,
                          parentId: page.id,
                        );
                      case 'up':
                        if (idx > 0) {
                          await moveRootBlock(
                            editorState,
                            fromIndex: idx,
                            toIndex: idx - 1,
                          );
                        }
                      case 'down':
                        if (idx >= 0 && idx < count - 1) {
                          await moveRootBlock(
                            editorState,
                            fromIndex: idx,
                            toIndex: idx + 1,
                          );
                        }
                      case 'renomear':
                        await renamePageFlow(context, ref, page);
                      case 'exportar':
                        await exportPageFlow(context, ref, page);
                      case 'excluir':
                        final ok = await deletePageFlow(context, ref, page);
                        if (ok) onDeleteBlock();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'sub', child: Text(l10n.pageNewSub)),
                    if (idx > 0)
                      PopupMenuItem(
                        value: 'up',
                        child: Text(l10n.actionMoveUp),
                      ),
                    if (idx >= 0 && idx < count - 1)
                      PopupMenuItem(
                        value: 'down',
                        child: Text(l10n.actionMoveDown),
                      ),
                    PopupMenuItem(
                      value: 'renomear',
                      child: Text(l10n.actionRename),
                    ),
                    PopupMenuItem(
                      value: 'exportar',
                      child: Text(l10n.pageExportMd),
                    ),
                    PopupMenuItem(
                      value: 'excluir',
                      child: Text(l10n.actionDelete),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
