import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../shared/widgets/number_stepper.dart';
import 'block_drag_reorder.dart';
import 'table_ops.dart';

/// Resultado da folha de criação de tabela.
typedef TableSizeChoice = ({int cols, int rows, bool headerRow});

/// Folha para escolher colunas, linhas e cabeçalho antes de inserir a tabela.
Future<TableSizeChoice?> showTableSizeSheet(BuildContext context) {
  return showModalBottomSheet<TableSizeChoice>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const _TableSizeSheet(),
  );
}

class _TableSizeSheet extends StatefulWidget {
  const _TableSizeSheet();

  @override
  State<_TableSizeSheet> createState() => _TableSizeSheetState();
}

class _TableSizeSheetState extends State<_TableSizeSheet> {
  static const _presets = [(2, 2), (2, 3), (3, 3), (3, 4)];

  int _cols = 2;
  int _rows = 3;
  bool _headerRow = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final space = context.space;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(space.page, 0, space.page, space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.editorTableInsert, style: context.text.titleLarge),
            SizedBox(height: space.md),
            Wrap(
              spacing: space.sm,
              runSpacing: space.xs,
              children: [
                for (final (cols, rows) in _presets)
                  ChoiceChip(
                    label: Text('$cols × $rows'),
                    selected: _cols == cols && _rows == rows,
                    onSelected: (_) => setState(() {
                      _cols = cols;
                      _rows = rows;
                    }),
                  ),
              ],
            ),
            SizedBox(height: space.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.editorTableColumns, style: context.text.bodyLarge),
                NumberStepper(
                  value: _cols,
                  min: kMinTableCols,
                  max: kMaxTableCols,
                  semanticLabel: l10n.editorTableColumns,
                  onChanged: (v) => setState(() => _cols = v),
                ),
              ],
            ),
            SizedBox(height: space.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.editorTableRows, style: context.text.bodyLarge),
                NumberStepper(
                  value: _rows,
                  min: kMinTableRows,
                  max: kMaxTableRows,
                  semanticLabel: l10n.editorTableRows,
                  onChanged: (v) => setState(() => _rows = v),
                ),
              ],
            ),
            SizedBox(height: space.xs),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.editorTableHeaderRow),
              value: _headerRow,
              onChanged: (v) => setState(() => _headerRow = v),
            ),
            SizedBox(height: space.md),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context)
                      .pop((cols: _cols, rows: _rows, headerRow: _headerRow)),
              child: Text(l10n.actionInsert),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bloco de tabela responsivo no tema do Cadence: sem botões `+` no modo
/// leitura e com barra compacta de edição/exclusão no modo edição.
class CadenceTableBlockComponentBuilder extends BlockComponentBuilder {
  CadenceTableBlockComponentBuilder({
    required this.editorState,
    required this.bookColorKey,
    this.dragController,
    super.configuration,
  });

  final EditorState editorState;
  final String bookColorKey;
  final BlockDragController? dragController;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _CadenceTableBlockWidget(
      key: node.key,
      node: node,
      editorState: editorState,
      bookColorKey: bookColorKey,
      dragController: dragController,
      configuration: configuration,
    );
  }

  @override
  BlockComponentValidate get validate => (node) {
    final (:cols, :rows) = tableDimensions(node);
    return cols > 0 && rows > 0 && node.children.length == cols * rows;
  };
}

class _CadenceTableBlockWidget extends BlockComponentStatefulWidget {
  const _CadenceTableBlockWidget({
    super.key,
    required super.node,
    required this.editorState,
    required this.bookColorKey,
    this.dragController,
    super.configuration = const BlockComponentConfiguration(),
  });

  final EditorState editorState;
  final String bookColorKey;
  final BlockDragController? dragController;

  @override
  State<_CadenceTableBlockWidget> createState() =>
      _CadenceTableBlockWidgetState();
}

class _CadenceTableBlockWidgetState extends State<_CadenceTableBlockWidget>
    with SelectableMixin, BlockComponentConfigurable {
  static const double _wideColWidth = 116;

  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  final _tableKey = GlobalKey();
  final _scrollController = ScrollController();

  void _onNodeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    node.addListener(_onNodeChanged);
    widget.editorState.selectionNotifier.addListener(_onSelectionChanged);
  }

  void _onSelectionChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant _CadenceTableBlockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node) {
      oldWidget.node.removeListener(_onNodeChanged);
      widget.node.addListener(_onNodeChanged);
    }
    if (oldWidget.editorState != widget.editorState) {
      oldWidget.editorState.selectionNotifier.removeListener(
        _onSelectionChanged,
      );
      widget.editorState.selectionNotifier.addListener(_onSelectionChanged);
    }
  }

  @override
  void dispose() {
    node.removeListener(_onNodeChanged);
    widget.editorState.selectionNotifier.removeListener(_onSelectionChanged);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (:cols, :rows) = tableDimensions(node);
    final headerRow = isTableHeaderRow(node);
    final wide = isTableWide(node) || cols > 3;
    final colors = context.colors;
    final space = context.space;
    final radius = BorderRadius.circular(context.radius.md);
    final headerTint = context.palette.byName(widget.bookColorKey).tint;
    final editable = widget.editorState.editable;
    final hasCursorInside = activeTableCell(widget.editorState, node) != null;

    Widget tableWidget = ClipRRect(
      borderRadius: radius,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: radius,
        ),
        child: Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
          defaultColumnWidth: wide
              ? const FixedColumnWidth(_wideColWidth)
              : const FlexColumnWidth(),
          border: TableBorder.symmetric(
            inside: BorderSide(color: colors.outlineVariant),
          ),
          children: [
            for (var r = 0; r < rows; r++)
              TableRow(
                decoration: headerRow && r == 0
                    ? BoxDecoration(color: headerTint)
                    : null,
                children: [
                  for (var c = 0; c < cols; c++) _buildCell(context, c, r),
                ],
              ),
          ],
        ),
      ),
    );

    if (wide) {
      tableWidget = Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          child: tableWidget,
        ),
      );
    }

    Widget content = Column(
      key: _tableKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (editable && hasCursorInside)
          _TableEditBar(
            editorState: widget.editorState,
            tableNode: node,
            cols: cols,
            rows: rows,
            wide: isTableWide(node),
            dragController: widget.dragController,
          ),
        tableWidget,
      ],
    );

    content = Padding(
      padding: EdgeInsets.symmetric(vertical: space.sm),
      child: content,
    );

    return BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: widget.editorState.selectionNotifier,
      remoteSelection: widget.editorState.remoteSelections,
      blockColor: widget.editorState.editorStyle.selectionColor,
      supportTypes: const [BlockSelectionType.block],
      child: content,
    );
  }

  void _focusCell(Node child, Offset globalPosition) {
    if (!widget.editorState.editable) return;
    final pos =
        child.selectable?.getPositionInOffset(globalPosition) ??
        Position(path: child.path, offset: child.delta?.length ?? 0);
    widget.editorState.updateSelectionWithReason(
      Selection.collapsed(pos),
      reason: SelectionUpdateReason.uiEvent,
      customSelectionType: SelectionType.inline,
    );
  }

  Widget _buildCell(BuildContext context, int col, int row) {
    final cell = findTableCell(node, col, row);
    final child = cell?.children.firstOrNull;
    final space = context.space;
    if (child == null) return const SizedBox.shrink();
    // Intercepta o toque diretamente na célula (X e Y), evitando a busca
    // binária apenas por Y do MobileSelectionService (que jogava o cursor
    // para a última coluna).
    return GestureDetector(
      key: ValueKey('table-cell-${node.id}-$col-$row'),
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) => _focusCell(child, details.globalPosition),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: space.sm,
            vertical: space.xs,
          ),
          child: widget.editorState.renderer.build(context, child),
        ),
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
    final tableBox = _tableKey.currentContext?.findRenderObject();
    if (parentBox != null && tableBox is RenderBox) {
      return [
        tableBox.localToGlobal(Offset.zero, ancestor: parentBox) &
            tableBox.size,
      ];
    }
    return parentBox == null ? const [] : [Offset.zero & parentBox.size];
  }

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) {
    final tableBox = _tableKey.currentContext?.findRenderObject();
    if (tableBox is RenderBox) return Offset.zero & tableBox.size;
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

class _TableEditBar extends StatelessWidget {
  const _TableEditBar({
    required this.editorState,
    required this.tableNode,
    required this.cols,
    required this.rows,
    required this.wide,
    this.dragController,
  });

  final EditorState editorState;
  final Node tableNode;
  final int cols;
  final int rows;
  final bool wide;
  final BlockDragController? dragController;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final space = context.space;
    return Padding(
      padding: EdgeInsets.only(bottom: space.xs),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: space.sm, vertical: space.xs),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(context.radius.sm),
        ),
        child: Row(
          children: [
            BlockDragHandle(
              node: tableNode,
              controller: dragController,
              label: l10n.editorBlockTable,
              tooltip: l10n.editorDragToMove,
            ),
            Text(
              '$cols×$rows',
              style: context.text.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            SizedBox(width: space.sm),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MiniTableAction(
                      icon: AppIcons.viewDay,
                      badge: '+',
                      tooltip: l10n.editorTableAddRow,
                      onPressed: rows < kMaxTableRows
                          ? () => addTableRow(editorState, tableNode)
                          : null,
                    ),
                    _MiniTableAction(
                      icon: AppIcons.viewDay,
                      badge: '−',
                      tooltip: l10n.editorTableRemoveRow,
                      onPressed: () => removeTableRow(editorState, tableNode),
                    ),
                    SizedBox(width: space.xs),
                    _MiniTableAction(
                      icon: AppIcons.viewWeek,
                      badge: '+',
                      tooltip: l10n.editorTableAddColumn,
                      onPressed: cols < kMaxTableCols
                          ? () => addTableCol(editorState, tableNode)
                          : null,
                    ),
                    _MiniTableAction(
                      icon: AppIcons.viewWeek,
                      badge: '−',
                      tooltip: l10n.editorTableRemoveColumn,
                      onPressed: () => removeTableCol(editorState, tableNode),
                    ),
                  ],
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: l10n.editorTableOptions,
              icon: Icon(
                AppIcons.more,
                size: AppIconSize.standard,
                color: colors.onSurfaceVariant,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onSelected: (value) => switch (value) {
                'header' => toggleTableHeader(editorState, tableNode),
                'wide' => toggleTableWide(editorState, tableNode),
                'delete' => deleteTable(editorState, tableNode),
                _ => null,
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'header',
                  child: Text(l10n.editorTableToggleHeader),
                ),
                PopupMenuItem(
                  value: 'wide',
                  child: Text(
                    wide ? l10n.editorTableFitWidth : l10n.editorTableWideWidth,
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(l10n.editorTableDelete),
                ),
              ],
            ),
            SizedBox(width: space.xs),
            IconButton(
              tooltip: l10n.editorTableDelete,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                AppIcons.delete,
                size: AppIconSize.standard,
                color: colors.error,
              ),
              onPressed: () => deleteTable(editorState, tableNode),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniTableAction extends StatelessWidget {
  const _MiniTableAction({
    required this.icon,
    required this.badge,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String badge;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = onPressed == null
        ? colors.onSurface.withValues(alpha: 0.38)
        : colors.onSurface;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(context.radius.sm),
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.space.sm,
            vertical: context.space.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(badge, style: context.text.labelMedium?.copyWith(color: fg)),
              Icon(icon, size: AppIconSize.meta, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}
