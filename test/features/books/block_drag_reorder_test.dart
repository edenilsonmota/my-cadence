import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/features/books/block_drag_reorder.dart';

void main() {
  test(
    'moveRootBlock move bloco para cima e para baixo corretamente',
    () async {
      final editor = EditorState(
        document: Document(
          root: pageNode(
            children: [
              paragraphNode(text: 'A'),
              paragraphNode(text: 'B'),
              paragraphNode(text: 'C'),
            ],
          ),
        ),
      );
      addTearDown(editor.dispose);

      List<String> texts() => [
        for (final n in editor.document.root.children) n.delta!.toPlainText(),
      ];

      // Move A (0) para baixo (1) -> [B, A, C].
      expect(await moveRootBlock(editor, fromIndex: 0, toIndex: 1), isTrue);
      expect(texts(), ['B', 'A', 'C']);

      // Move B (0) para o fim (2) -> [A, C, B].
      expect(await moveRootBlock(editor, fromIndex: 0, toIndex: 2), isTrue);
      expect(texts(), ['A', 'C', 'B']);

      // Move B (2) para o topo (0) -> [B, A, C].
      expect(await moveRootBlock(editor, fromIndex: 2, toIndex: 0), isTrue);
      expect(texts(), ['B', 'A', 'C']);

      // Desfazer restaura [A, C, B].
      editor.undoManager.undo();
      expect(texts(), ['A', 'C', 'B']);
    },
  );

  test(
    'dropSlotToFinalIndex e computeDropTarget calculam slot e linha guia',
    () {
      expect(
        dropSlotToFinalIndex(fromIndex: 0, slotIndex: 2, blockCount: 3),
        1,
      );
      expect(
        dropSlotToFinalIndex(fromIndex: 0, slotIndex: 3, blockCount: 3),
        2,
      );
      expect(
        dropSlotToFinalIndex(fromIndex: 2, slotIndex: 0, blockCount: 3),
        0,
      );

      const blocks = <BlockVerticalBounds>[
        (index: 0, top: 100, bottom: 160),
        (index: 1, top: 160, bottom: 240),
        (index: 2, top: 240, bottom: 300),
      ];
      // Acima do meio do bloco 0 -> antes do 0 (guideY = 100).
      expect(computeDropTarget(pointerY: 120, blocks: blocks, blockCount: 3), (
        slotIndex: 0,
        guideY: 100.0,
      ));
      // Entre meio do 0 e meio do 1 -> antes do 1 (guideY = 160).
      expect(computeDropTarget(pointerY: 180, blocks: blocks, blockCount: 3), (
        slotIndex: 1,
        guideY: 160.0,
      ));
      // Abaixo do meio do último bloco -> depois do 2 (slot 3, guideY = 300).
      expect(computeDropTarget(pointerY: 290, blocks: blocks, blockCount: 3), (
        slotIndex: 3,
        guideY: 300.0,
      ));
    },
  );
}
