import 'dart:async';
import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import 'block_drag_reorder.dart';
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

/// Bloco de imagem do My Cadence: visual limpo (sem barra fixa acima da foto).
/// - Toque curto: abre em tela cheia com zoom.
/// - Segurar e soltar: abre folha de opções (tamanho P/M/G, mover, excluir).
/// - Segurar e arrastar: move a imagem entre os blocos com linha guia visual.
class CadenceImageBlockComponentBuilder extends BlockComponentBuilder {
  CadenceImageBlockComponentBuilder({
    required this.editorState,
    required this.attachments,
    this.dragController,
    super.configuration,
  });

  final EditorState editorState;
  final AttachmentStore attachments;
  final BlockDragController? dragController;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _CadenceImageBlockWidget(
      key: node.key,
      node: node,
      editorState: editorState,
      attachments: attachments,
      dragController: dragController,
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
    this.dragController,
    super.configuration = const BlockComponentConfiguration(),
  });

  final EditorState editorState;
  final AttachmentStore attachments;
  final BlockDragController? dragController;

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
  Offset? _longPressStartGlobal;
  bool _didDrag = false;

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

  @override
  void initState() {
    super.initState();
    _refreshResolution();
    node.addListener(_onNodeChanged);
  }

  @override
  void didUpdateWidget(covariant _CadenceImageBlockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node) {
      oldWidget.node.removeListener(_onNodeChanged);
      widget.node.addListener(_onNodeChanged);
    }
    _refreshResolution();
  }

  @override
  void dispose() {
    node.removeListener(_onNodeChanged);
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

  Future<void> _showOptionsSheet(Widget? fullScreenImage) async {
    final l10n = context.l10n;
    final currentWidth = (node.attributes[ImageBlockKeys.width] as num?)
        ?.toDouble();
    final isSmall = currentWidth != null && currentWidth <= 200;
    final isMedium =
        currentWidth != null && currentWidth > 200 && currentWidth <= 300;
    final isFull = currentWidth == null || currentWidth > 300;
    final idx = node.path.length == 1 ? node.path.first : -1;
    final count = widget.editorState.document.root.children.length;

    final action = await showModalBottomSheet<String>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: sheetCtx.space.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  sheetCtx.space.page,
                  0,
                  sheetCtx.space.page,
                  sheetCtx.space.sm,
                ),
                child: Text(
                  l10n.editorImageOptions,
                  style: sheetCtx.text.titleLarge,
                ),
              ),
              ListTile(
                leading: const Icon(AppIcons.gallery),
                title: Text(l10n.editorImageSizeSmallLabel),
                trailing: isSmall ? const Icon(AppIcons.check) : null,
                onTap: () => Navigator.of(sheetCtx).pop('small'),
              ),
              ListTile(
                leading: const Icon(AppIcons.gallery),
                title: Text(l10n.editorImageSizeMediumLabel),
                trailing: isMedium ? const Icon(AppIcons.check) : null,
                onTap: () => Navigator.of(sheetCtx).pop('medium'),
              ),
              ListTile(
                leading: const Icon(AppIcons.gallery),
                title: Text(l10n.editorImageSizeLargeLabel),
                trailing: isFull ? const Icon(AppIcons.check) : null,
                onTap: () => Navigator.of(sheetCtx).pop('full'),
              ),
              const Divider(height: 1),
              if (idx > 0)
                ListTile(
                  leading: const Icon(AppIcons.arrowUp),
                  title: Text(l10n.actionMoveUp),
                  onTap: () => Navigator.of(sheetCtx).pop('up'),
                ),
              if (idx >= 0 && idx < count - 1)
                ListTile(
                  leading: const Icon(AppIcons.arrowDown),
                  title: Text(l10n.actionMoveDown),
                  onTap: () => Navigator.of(sheetCtx).pop('down'),
                ),
              if (fullScreenImage != null)
                ListTile(
                  leading: const Icon(AppIcons.read),
                  title: Text(l10n.editorImageViewFull),
                  onTap: () => Navigator.of(sheetCtx).pop('zoom'),
                ),
              ListTile(
                leading: Icon(AppIcons.delete, color: sheetCtx.colors.error),
                title: Text(
                  l10n.editorImageDelete,
                  style: sheetCtx.text.bodyLarge?.copyWith(
                    color: sheetCtx.colors.error,
                  ),
                ),
                onTap: () => Navigator.of(sheetCtx).pop('delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'small':
        _setWidth(_sizeSmall);
      case 'medium':
        _setWidth(_sizeMedium);
      case 'full':
        _setWidth(null);
      case 'up':
        if (idx > 0) {
          await moveRootBlock(
            widget.editorState,
            fromIndex: idx,
            toIndex: idx - 1,
          );
        }
      case 'down':
        if (idx >= 0 && idx < count - 1) {
          await moveRootBlock(
            widget.editorState,
            fromIndex: idx,
            toIndex: idx + 1,
          );
        }
      case 'zoom':
        if (fullScreenImage != null) _openFullScreen(fullScreenImage);
      case 'delete':
        _deleteImage();
    }
  }

  Widget _wrapGestures(
    BuildContext context, {
    required Widget child,
    Widget? fullScreenImage,
  }) {
    final dragCtrl = widget.dragController;
    final label = context.l10n.editorBlockImage;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: fullScreenImage == null
          ? null
          : () => _openFullScreen(fullScreenImage),
      onLongPressStart: (details) {
        _longPressStartGlobal = details.globalPosition;
        _didDrag = false;
      },
      onLongPressMoveUpdate: (details) {
        if (dragCtrl == null || node.path.length != 1) return;
        final origin = _longPressStartGlobal;
        if (!_didDrag &&
            origin != null &&
            (details.globalPosition - origin).distance > 12) {
          _didDrag = true;
          dragCtrl.startDrag(
            blockIndex: node.path.first,
            label: label,
            globalPosition: details.globalPosition,
          );
        }
        if (_didDrag) {
          dragCtrl.updateDrag(details.globalPosition);
        }
      },
      onLongPressEnd: (_) {
        final dragged = _didDrag;
        _longPressStartGlobal = null;
        _didDrag = false;
        if (dragged) {
          unawaited(dragCtrl?.endDrag());
        } else {
          unawaited(_showOptionsSheet(fullScreenImage));
        }
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final src = (node.attributes[ImageBlockKeys.url] as String?) ?? '';
    final width = (node.attributes[ImageBlockKeys.width] as num?)?.toDouble();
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
            return _wrapGestures(
              context,
              child: _ImagePlaceholder(
                icon: AppIcons.cloudOff,
                message: context.l10n.editorImageUnavailable,
              ),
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
          return _wrapGestures(
            context,
            child: img,
            fullScreenImage: Image.file(file, fit: BoxFit.contain),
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
      imageBody = _wrapGestures(
        context,
        child: img,
        fullScreenImage: Image.network(src, fit: BoxFit.contain),
      );
    } else if (src.isNotEmpty) {
      final file = File(src);
      imageBody = file.existsSync()
          ? _wrapGestures(
              context,
              child: Image.file(file, fit: BoxFit.contain),
              fullScreenImage: Image.file(file, fit: BoxFit.contain),
            )
          : _wrapGestures(
              context,
              child: _ImagePlaceholder(
                icon: AppIcons.error,
                message: context.l10n.editorImageUnavailable,
              ),
            );
    } else {
      imageBody = _wrapGestures(
        context,
        child: _ImagePlaceholder(
          icon: AppIcons.error,
          message: context.l10n.editorImageUnavailable,
        ),
      );
    }

    final framedImage = Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 48,
          minHeight: 48,
          maxWidth: width ?? double.infinity,
        ),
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
      child: framedImage,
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
