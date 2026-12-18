import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_theme.dart';

/// Move um bloco raiz de [fromIndex] para a posição final [toIndex]
/// (`0..children.length - 1`) em uma transação atômica compatível com Desfazer.
/// Insere antes de excluir para evitar deslocamento de path pelo
/// `transformOperation` do AppFlowy Editor.
Future<bool> moveRootBlock(
  EditorState editorState, {
  required int fromIndex,
  required int toIndex,
  List<int> selectionSubPath = const [],
  int selectionOffset = 0,
}) async {
  final children = editorState.document.root.children;
  if (fromIndex < 0 || fromIndex >= children.length) return false;
  final clampedTo = toIndex.clamp(0, children.length - 1);
  if (clampedTo == fromIndex) return false;

  final node = children[fromIndex];
  final copy = node.deepCopy();
  final insertAt = clampedTo > fromIndex ? clampedTo + 1 : clampedTo;

  if (editorState.undoManager.undoStack.isNonEmpty) {
    editorState.undoManager.undoStack.last.seal();
  }
  final tx = editorState.transaction
    ..insertNode([insertAt], copy)
    ..deleteNode(node);
  if (selectionSubPath.isNotEmpty || node.delta != null) {
    tx.afterSelection = Selection.collapsed(
      Position(path: [clampedTo, ...selectionSubPath], offset: selectionOffset),
    );
  }
  await editorState.apply(tx, skipHistoryDebounce: true);
  return true;
}

/// Converte um slot de inserção (`0..blockCount`, onde `0` = antes do 1º bloco
/// e `blockCount` = depois do último) no índice final pós-remoção de [fromIndex].
int dropSlotToFinalIndex({
  required int fromIndex,
  required int slotIndex,
  required int blockCount,
}) {
  if (blockCount <= 1) return 0;
  final clampedSlot = slotIndex.clamp(0, blockCount);
  final raw = clampedSlot > fromIndex ? clampedSlot - 1 : clampedSlot;
  return raw.clamp(0, blockCount - 1);
}

/// Retângulo vertical de um bloco raiz em coordenadas globais (para cálculo
/// puro do alvo de soltura e posição Y da linha guia).
typedef BlockVerticalBounds = ({int index, double top, double bottom});

/// Dado [pointerY] (Y global do dedo) e a lista de limites verticais dos blocos
/// visíveis, retorna o slot de inserção (`0..blockCount`) e a coordenada Y
/// global da linha guia.
({int slotIndex, double guideY})? computeDropTarget({
  required double pointerY,
  required List<BlockVerticalBounds> blocks,
  required int blockCount,
}) {
  if (blocks.isEmpty || blockCount <= 0) return null;
  final sorted = [...blocks]..sort((a, b) => a.index.compareTo(b.index));
  for (final b in sorted) {
    final mid = (b.top + b.bottom) / 2;
    if (pointerY < mid) {
      return (slotIndex: b.index, guideY: b.top);
    }
  }
  final last = sorted.last;
  return (
    slotIndex: (last.index + 1).clamp(0, blockCount),
    guideY: last.bottom,
  );
}

/// Controlador de arrasto de blocos com linha guia visual sobre o editor.
class BlockDragController extends ChangeNotifier {
  BlockDragController(this.editorState);

  final EditorState editorState;

  int? _draggingIndex;
  int? _targetSlotIndex;
  double? _guideGlobalY;
  Offset? _pointerGlobal;
  String? _label;

  bool get isDragging => _draggingIndex != null;
  int? get draggingIndex => _draggingIndex;
  int? get targetSlotIndex => _targetSlotIndex;
  double? get guideGlobalY => _guideGlobalY;
  Offset? get pointerGlobal => _pointerGlobal;
  String? get label => _label;

  void startDrag({
    required int blockIndex,
    required String label,
    required Offset globalPosition,
  }) {
    final count = editorState.document.root.children.length;
    if (blockIndex < 0 || blockIndex >= count || count <= 1) return;
    HapticFeedback.mediumImpact();
    _draggingIndex = blockIndex;
    _label = label;
    _pointerGlobal = globalPosition;
    _updateTarget(globalPosition);
    notifyListeners();
  }

  void updateDrag(Offset globalPosition) {
    if (!isDragging) return;
    _pointerGlobal = globalPosition;
    _updateTarget(globalPosition);
    notifyListeners();
  }

  Future<void> endDrag() async {
    final from = _draggingIndex;
    final slot = _targetSlotIndex;
    _reset();
    if (from == null || slot == null || editorState.isDisposed) return;
    final count = editorState.document.root.children.length;
    final finalIndex = dropSlotToFinalIndex(
      fromIndex: from,
      slotIndex: slot,
      blockCount: count,
    );
    if (finalIndex != from) {
      await moveRootBlock(editorState, fromIndex: from, toIndex: finalIndex);
    }
  }

  void cancelDrag() {
    if (!isDragging) return;
    _reset();
  }

  void _reset() {
    _draggingIndex = null;
    _targetSlotIndex = null;
    _guideGlobalY = null;
    _pointerGlobal = null;
    _label = null;
    notifyListeners();
  }

  void _updateTarget(Offset globalPosition) {
    final children = editorState.document.root.children;
    final bounds = <BlockVerticalBounds>[];
    for (var i = 0; i < children.length; i++) {
      final ro = children[i].key.currentContext?.findRenderObject();
      if (ro is RenderBox && ro.hasSize && ro.attached) {
        final topLeft = ro.localToGlobal(Offset.zero);
        bounds.add((
          index: i,
          top: topLeft.dy,
          bottom: topLeft.dy + ro.size.height,
        ));
      }
    }
    final target = computeDropTarget(
      pointerY: globalPosition.dy,
      blocks: bounds,
      blockCount: children.length,
    );
    if (target != null) {
      _targetSlotIndex = target.slotIndex;
      _guideGlobalY = target.guideY;
    }
  }
}

/// Camada sobreposta ao editor que desenha a linha guia horizontal e o rótulo
/// flutuante enquanto o usuário arrasta um bloco (imagem, código, tabela, etc.).
class BlockDragGuideOverlay extends StatelessWidget {
  const BlockDragGuideOverlay({
    required this.controller,
    required this.stackKey,
    super.key,
  });

  final BlockDragController controller;
  final GlobalKey stackKey;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.isDragging) return const SizedBox.shrink();
        final stackBox =
            stackKey.currentContext?.findRenderObject() as RenderBox?;
        if (stackBox == null || !stackBox.hasSize) {
          return const SizedBox.shrink();
        }
        final guideGlobalY = controller.guideGlobalY;
        final pointerGlobal = controller.pointerGlobal;
        final colors = context.colors;
        final space = context.space;

        double? localGuideY;
        if (guideGlobalY != null) {
          localGuideY = stackBox
              .globalToLocal(Offset(0, guideGlobalY))
              .dy
              .clamp(4.0, stackBox.size.height - 4.0);
        }
        Offset? localPointer;
        if (pointerGlobal != null) {
          localPointer = stackBox.globalToLocal(pointerGlobal);
        }

        return IgnorePointer(
          child: Stack(
            children: [
              if (localGuideY != null)
                Positioned(
                  left: space.page,
                  right: space.page,
                  top: localGuideY - 4,
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Container(height: 2.5, color: colors.primary),
                      ),
                    ],
                  ),
                ),
              if (localPointer != null && controller.label != null)
                Positioned(
                  left: (localPointer.dx - 48).clamp(
                    space.page,
                    (stackBox.size.width - 140).clamp(space.page, 9999.0),
                  ),
                  top: (localPointer.dy - 48).clamp(
                    space.sm,
                    (stackBox.size.height - 44).clamp(space.sm, 9999.0),
                  ),
                  child: Material(
                    elevation: 4,
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(context.radius.pill),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: space.md,
                        vertical: space.xs,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIcons.dragHandle,
                            size: AppIconSize.meta,
                            color: colors.onPrimaryContainer,
                          ),
                          SizedBox(width: space.xs),
                          Text(
                            controller.label!,
                            style: context.text.labelMedium?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Alça compacta (`⋮⋮`) que permite segurar e arrastar um bloco raiz com a
/// linha guia visual.
class BlockDragHandle extends StatelessWidget {
  const BlockDragHandle({
    required this.node,
    required this.controller,
    required this.label,
    required this.tooltip,
    super.key,
  });

  final Node node;
  final BlockDragController? controller;
  final String label;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final ctrl = controller;
    if (ctrl == null || node.path.length != 1) return const SizedBox.shrink();
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (d) => ctrl.startDrag(
          blockIndex: node.path.first,
          label: label,
          globalPosition: d.globalPosition,
        ),
        onVerticalDragUpdate: (d) => ctrl.updateDrag(d.globalPosition),
        onVerticalDragEnd: (_) => ctrl.endDrag(),
        onVerticalDragCancel: ctrl.cancelDrag,
        onLongPressStart: (d) => ctrl.startDrag(
          blockIndex: node.path.first,
          label: label,
          globalPosition: d.globalPosition,
        ),
        onLongPressMoveUpdate: (d) => ctrl.updateDrag(d.globalPosition),
        onLongPressEnd: (_) => ctrl.endDrag(),
        child: Padding(
          padding: EdgeInsets.all(context.space.xs),
          child: Icon(
            AppIcons.dragHandle,
            size: AppIconSize.meta,
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
