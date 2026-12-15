import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import 'book_attachments.dart';

/// Escolha de origem de imagem no editor.
enum InsertImageChoice { camera, gallery, url }

/// Bottom sheet com as 3 origens de imagem: câmera, galeria ou link (URL).
Future<InsertImageChoice?> showInsertImageSheet(BuildContext context) {
  final l10n = context.l10n;
  return showModalBottomSheet<InsertImageChoice>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(AppIcons.camera),
            title: Text(l10n.editorImageCamera),
            onTap: () => Navigator.of(context).pop(InsertImageChoice.camera),
          ),
          ListTile(
            leading: const Icon(AppIcons.gallery),
            title: Text(l10n.editorImageGallery),
            onTap: () => Navigator.of(context).pop(InsertImageChoice.gallery),
          ),
          ListTile(
            leading: const Icon(AppIcons.link),
            title: Text(l10n.editorImageByLink),
            onTap: () => Navigator.of(context).pop(InsertImageChoice.url),
          ),
        ],
      ),
    ),
  );
}

/// Bloco de imagem do My Cadence: suporta anexos locais (`cadence-asset://`)
/// e URLs externas, visualização em tela cheia com zoom, ajuste de tamanho e
/// exclusão atômica no modo edição.
class CadenceImageBlockComponentBuilder extends BlockComponentBuilder {
  CadenceImageBlockComponentBuilder({
    required this.editorState,
    required this.attachments,
    super.configuration,
  });

  final EditorState editorState;
  final AttachmentStore attachments;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _CadenceImageBlockWidget(
      key: node.key,
      node: node,
      editorState: editorState,
      attachments: attachments,
      configuration: configuration,
    );
  }

  @override
  BlockComponentValidate get validate =>
      (node) => node.delta == null && node.children.isEmpty;
}

class _CadenceImageBlockWidget extends BlockComponentStatefulWidget {
  const _CadenceImageBlockWidget({
    super.key,
    required super.node,
    required this.editorState,
    required this.attachments,
    super.configuration = const BlockComponentConfiguration(),
  });

  final EditorState editorState;
  final AttachmentStore attachments;

  @override
  State<_CadenceImageBlockWidget> createState() =>
      _CadenceImageBlockWidgetState();
}

class _CadenceImageBlockWidgetState extends State<_CadenceImageBlockWidget>
    with SelectableMixin, BlockComponentConfigurable {
  static const double _sizeSmall = 180;
  static const double _sizeMedium = 280;

  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  final _imageKey = GlobalKey();
  Future<File?>? _resolvedFile;
  String? _resolvedSrc;

  void _onNodeChanged() {
    if (mounted) {
      _refreshResolution();
      setState(() {});
    }
  }

  void _refreshResolution() {
    final src = (node.attributes[ImageBlockKeys.url] as String?) ?? '';
    if (src != _resolvedSrc) {
      _resolvedSrc = src;
      _resolvedFile = isCadenceAsset(src)
          ? widget.attachments.resolve(src)
          : null;
    }
  }

  void _onSelectionChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _refreshResolution();
    node.addListener(_onNodeChanged);
    widget.editorState.selectionNotifier.addListener(_onSelectionChanged);
  }

  @override
  void didUpdateWidget(covariant _CadenceImageBlockWidget oldWidget) {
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
    _refreshResolution();
  }

  @override
  void dispose() {
    node.removeListener(_onNodeChanged);
    widget.editorState.selectionNotifier.removeListener(_onSelectionChanged);
    super.dispose();
  }

  void _setWidth(double? width) {
    if (widget.editorState.undoManager.undoStack.isNonEmpty) {
      widget.editorState.undoManager.undoStack.last.seal();
    }
    final tx = widget.editorState.transaction
      ..updateNode(node, {ImageBlockKeys.width: width});
    widget.editorState.apply(tx, skipHistoryDebounce: true);
  }

  void _deleteImage() {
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

  void _openFullScreen(Widget image) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: context.colors.scrim,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(minScale: 1, maxScale: 4, child: image),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + context.space.sm,
              right: context.space.sm,
              child: IconButton.filledTonal(
                tooltip: context.l10n.actionClose,
                icon: const Icon(AppIcons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final src = (node.attributes[ImageBlockKeys.url] as String?) ?? '';
    final width = (node.attributes[ImageBlockKeys.width] as num?)?.toDouble();
    final showEditBar =
        widget.editorState.editable && widget.editorState.selection != null;
    final colors = context.colors;
    final space = context.space;
    final radius = BorderRadius.circular(context.radius.md);

    Widget imageBody;
    if (isCadenceAsset(src)) {
      imageBody = FutureBuilder<File?>(
        future: _resolvedFile,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _ImagePlaceholder(
              icon: AppIcons.gallery,
              message: null,
              loading: true,
            );
          }
          final file = snapshot.data;
          if (file == null) {
            return _ImagePlaceholder(
              icon: AppIcons.cloudOff,
              message: context.l10n.editorImageUnavailable,
            );
          }
          final img = Image.file(
            file,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _ImagePlaceholder(
              icon: AppIcons.error,
              message: context.l10n.editorImageUnavailable,
            ),
          );
          return GestureDetector(
            onTap: () => _openFullScreen(Image.file(file, fit: BoxFit.contain)),
            child: img,
          );
        },
      );
    } else if (src.startsWith('http://') || src.startsWith('https://')) {
      final img = Image.network(
        src,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _ImagePlaceholder(
          icon: AppIcons.error,
          message: context.l10n.editorImageUnavailable,
        ),
      );
      imageBody = GestureDetector(
        onTap: () => _openFullScreen(Image.network(src, fit: BoxFit.contain)),
        child: img,
      );
    } else if (src.isNotEmpty) {
      final file = File(src);
      imageBody = file.existsSync()
          ? GestureDetector(
              onTap: () =>
                  _openFullScreen(Image.file(file, fit: BoxFit.contain)),
              child: Image.file(file, fit: BoxFit.contain),
            )
          : _ImagePlaceholder(
              icon: AppIcons.error,
              message: context.l10n.editorImageUnavailable,
            );
    } else {
      imageBody = _ImagePlaceholder(
        icon: AppIcons.error,
        message: context.l10n.editorImageUnavailable,
      );
    }

    final framedImage = Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width ?? double.infinity),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: colors.outlineVariant),
            borderRadius: radius,
          ),
          child: ClipRRect(borderRadius: radius, child: imageBody),
        ),
      ),
    );

    final content = Padding(
      key: _imageKey,
      padding: EdgeInsets.symmetric(vertical: space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showEditBar)
            _ImageEditBar(
              currentWidth: width,
              onSelectWidth: _setWidth,
              onDelete: _deleteImage,
            ),
          framedImage,
        ],
      ),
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
    final box = _imageKey.currentContext?.findRenderObject();
    if (parentBox != null && box is RenderBox) {
      return [box.localToGlobal(Offset.zero, ancestor: parentBox) & box.size];
    }
    return parentBox == null ? const [] : [Offset.zero & parentBox.size];
  }

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) {
    final box = _imageKey.currentContext?.findRenderObject();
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

class _ImageEditBar extends StatelessWidget {
  const _ImageEditBar({
    required this.currentWidth,
    required this.onSelectWidth,
    required this.onDelete,
  });

  final double? currentWidth;
  final ValueChanged<double?> onSelectWidth;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final space = context.space;
    final small = currentWidth != null && currentWidth! <= 200;
    final medium =
        currentWidth != null && currentWidth! > 200 && currentWidth! <= 300;
    final full = currentWidth == null || currentWidth! > 300;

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
            _SizeChip(
              label: l10n.editorImageSizeSmall,
              selected: small,
              onTap: () =>
                  onSelectWidth(_CadenceImageBlockWidgetState._sizeSmall),
            ),
            SizedBox(width: space.xs),
            _SizeChip(
              label: l10n.editorImageSizeMedium,
              selected: medium,
              onTap: () =>
                  onSelectWidth(_CadenceImageBlockWidgetState._sizeMedium),
            ),
            SizedBox(width: space.xs),
            _SizeChip(
              label: l10n.editorImageSizeFull,
              selected: full,
              onTap: () => onSelectWidth(null),
            ),
            const Spacer(),
            IconButton(
              tooltip: l10n.editorImageDelete,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                AppIcons.delete,
                size: AppIconSize.standard,
                color: colors.error,
              ),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

class _SizeChip extends StatelessWidget {
  const _SizeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(context.radius.sm),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.space.sm,
          vertical: context.space.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.secondaryContainer : colors.surface,
          borderRadius: BorderRadius.circular(context.radius.sm),
        ),
        child: Text(
          label,
          style: context.text.labelMedium?.copyWith(
            color: selected
                ? colors.onSecondaryContainer
                : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({
    required this.icon,
    required this.message,
    this.loading = false,
  });

  final IconData icon;
  final String? message;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(space.xl),
      color: colors.surfaceContainerLow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            const SizedBox(
              width: AppIconSize.action,
              height: AppIconSize.action,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(
              icon,
              size: AppIconSize.feature,
              color: colors.onSurfaceVariant,
            ),
          if (message case final msg?) ...[
            SizedBox(height: space.sm),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
