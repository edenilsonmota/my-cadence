import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import 'block_drag_reorder.dart';
import 'link_preview.dart';

/// Escolha do usuário ao colar um link no editor (estilo Notion).
enum PastedLinkChoice { largeCover, compactCover, mention, keepText }

/// Folha automática ao detectar uma URL colada no editor: oferece Capa grande,
/// Capa pequena, Menção ou Manter como texto.
Future<PastedLinkChoice?> showPastedLinkActionSheet(
  BuildContext context, {
  required String url,
}) {
  return showModalBottomSheet<PastedLinkChoice>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final l10n = sheetContext.l10n;
      final colors = sheetContext.colors;
      final space = sheetContext.space;
      final isYouTube = extractYouTubeVideoId(url) != null;
      return SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: space.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  space.page,
                  0,
                  space.page,
                  space.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.editorPastedLinkTitle,
                            style: sheetContext.text.titleMedium,
                          ),
                        ),
                        if (isYouTube)
                          const Chip(
                            avatar: Icon(AppIcons.play, size: AppIconSize.meta),
                            label: Text('YouTube'),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                    SizedBox(height: space.xs),
                    Text(
                      url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sheetContext.text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(AppIcons.gallery),
                title: Text(l10n.editorLinkLargeCover),
                subtitle: Text(l10n.editorLinkLargeCoverHint),
                onTap: () =>
                    Navigator.of(sheetContext).pop(PastedLinkChoice.largeCover),
              ),
              ListTile(
                leading: const Icon(AppIcons.template),
                title: Text(l10n.editorLinkCompactCover),
                subtitle: Text(l10n.editorLinkCompactCoverHint),
                onTap: () =>
                    Navigator.of(sheetContext)
                        .pop(PastedLinkChoice.compactCover),
              ),
              ListTile(
                leading: const Icon(AppIcons.link),
                title: Text(l10n.editorLinkMention),
                subtitle: Text(l10n.editorLinkMentionHint),
                onTap: () =>
                    Navigator.of(sheetContext).pop(PastedLinkChoice.mention),
              ),
              ListTile(
                leading: const Icon(AppIcons.textFormat),
                title: Text(l10n.editorLinkKeepText),
                onTap: () =>
                    Navigator.of(sheetContext).pop(PastedLinkChoice.keepText),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Decora links inline (`href`) no editor para abrirem diretamente no navegador
/// ou aplicativo externo ao tocar, mesmo com edição fluida sempre ativa.
TextSpanDecoratorForAttribute buildCadenceTextSpanDecorator(
  Future<bool> Function(String url) openUrl,
) =>
    (
      BuildContext context,
      Node node,
      int index,
      TextInsert text,
      TextSpan before,
      TextSpan after,
    ) {
      final href = text.attributes?[AppFlowyRichTextKeys.href] as String?;
      if (href == null || href.isEmpty) return before;
      final recognizer = TapGestureRecognizer()
        ..onTap = () => unawaited(openUrl(href));
      return TextSpan(
        text: before.text,
        style: before.style,
        recognizer: recognizer,
      );
    };

/// Bloco visual de link rico: suporta capa grande (16:9 YouTube ou banner
/// Open Graph) e capa pequena (card horizontal compacto).
class CadenceLinkCardBlockComponentBuilder extends BlockComponentBuilder {
  CadenceLinkCardBlockComponentBuilder({
    required this.editorState,
    required this.openUrl,
    required this.fetchPreview,
    this.dragController,
    super.configuration,
  });

  final EditorState editorState;
  final Future<bool> Function(String url) openUrl;
  final Future<LinkCardData> Function(String url) fetchPreview;
  final BlockDragController? dragController;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _CadenceLinkCardWidget(
      key: node.key,
      node: node,
      editorState: editorState,
      openUrl: openUrl,
      fetchPreview: fetchPreview,
      dragController: dragController,
      configuration: configuration,
    );
  }

  @override
  BlockComponentValidate get validate =>
      (node) => (node.attributes[LinkCardBlockKeys.url] as String?) != null;
}

class _CadenceLinkCardWidget extends BlockComponentStatefulWidget {
  const _CadenceLinkCardWidget({
    super.key,
    required super.node,
    required this.editorState,
    required this.openUrl,
    required this.fetchPreview,
    this.dragController,
    super.configuration = const BlockComponentConfiguration(),
  });

  final EditorState editorState;
  final Future<bool> Function(String url) openUrl;
  final Future<LinkCardData> Function(String url) fetchPreview;
  final BlockDragController? dragController;

  @override
  State<_CadenceLinkCardWidget> createState() => _CadenceLinkCardWidgetState();
}

class _CadenceLinkCardWidgetState extends State<_CadenceLinkCardWidget>
    with SelectableMixin, BlockComponentConfigurable {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  final _cardKey = GlobalKey();
  bool _refreshing = false;

  void _onNodeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    node.addListener(_onNodeChanged);
  }

  @override
  void didUpdateWidget(covariant _CadenceLinkCardWidget oldWidget) {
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

  Future<void> _refresh() async {
    if (_refreshing) return;
    final current = LinkCardData.fromAttributes(node.attributes);
    if (current.url.isEmpty) return;
    setState(() => _refreshing = true);
    try {
      final fresh = (await widget.fetchPreview(current.url))
          .copyWith(style: current.style);
      if (!mounted || node.parent == null) return;
      final tx = widget.editorState.transaction
        ..updateNode(node, fresh.toAttributes());
      await widget.editorState.apply(
        tx,
        options: const ApplyOptions(source: TransactionSource.none),
        withUpdateSelection: false,
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _toggleStyle() {
    final current = LinkCardData.fromAttributes(node.attributes);
    final nextStyle = current.isCompact
        ? LinkCardStyle.large
        : LinkCardStyle.compact;
    if (widget.editorState.undoManager.undoStack.isNonEmpty) {
      widget.editorState.undoManager.undoStack.last.seal();
    }
    final tx = widget.editorState.transaction
      ..updateNode(node, {LinkCardBlockKeys.style: nextStyle});
    widget.editorState.apply(tx, skipHistoryDebounce: true);
  }

  void _convertToText() {
    final data = LinkCardData.fromAttributes(node.attributes);
    final label = formatMentionLabel(data);
    if (widget.editorState.undoManager.undoStack.isNonEmpty) {
      widget.editorState.undoManager.undoStack.last.seal();
    }
    final path = node.path;
    final paragraph = paragraphNode(
      delta: Delta()
        ..insert(label, attributes: {AppFlowyRichTextKeys.href: data.url}),
    );
    final tx = widget.editorState.transaction
      ..insertNode(path, paragraph)
      ..deleteNode(node)
      ..afterSelection = Selection.collapsed(
        Position(path: path, offset: label.length),
      );
    widget.editorState.apply(tx, skipHistoryDebounce: true);
  }

  void _deleteCard() {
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
    final data = LinkCardData.fromAttributes(node.attributes);
    final colors = context.colors;
    final space = context.space;
    final radius = BorderRadius.circular(context.radius.md);
    final editable = widget.editorState.editable;
    final trailing = editable ? _buildMenu(context, data) : null;

    final Widget cardBody;
    if (data.isCompact) {
      cardBody = _CompactLinkCardBody(
        data: data,
        refreshing: _refreshing,
        trailing: trailing,
      );
    } else if (data.isYouTube) {
      cardBody = _YouTubeCardBody(
        data: data,
        refreshing: _refreshing,
        trailing: trailing,
      );
    } else {
      cardBody = _WebLargeCardBody(
        data: data,
        refreshing: _refreshing,
        trailing: trailing,
      );
    }

    final dragCtrl = widget.dragController;
    final widgetCard = Padding(
      key: _cardKey,
      padding: EdgeInsets.symmetric(vertical: space.sm),
      child: GestureDetector(
        onLongPressStart: dragCtrl == null || node.path.length != 1
            ? null
            : (d) => dragCtrl.startDrag(
                blockIndex: node.path.first,
                label: data.title,
                globalPosition: d.globalPosition,
              ),
        onLongPressMoveUpdate: dragCtrl == null
            ? null
            : (d) => dragCtrl.updateDrag(d.globalPosition),
        onLongPressEnd: dragCtrl == null ? null : (_) => dragCtrl.endDrag(),
        child: Material(
          color: colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: colors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: data.url.isEmpty
                ? null
                : () => unawaited(widget.openUrl(data.url)),
            child: cardBody,
          ),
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
      child: widgetCard,
    );
  }

  Widget _buildMenu(BuildContext context, LinkCardData data) {
    final l10n = context.l10n;
    final idx = node.path.length == 1 ? node.path.first : -1;
    final count = widget.editorState.document.root.children.length;
    return PopupMenuButton<String>(
      tooltip: l10n.actionMoreOptions,
      icon: Icon(
        AppIcons.more,
        size: AppIconSize.standard,
        color: context.colors.onSurfaceVariant,
      ),
      onSelected: (value) => switch (value) {
        'open' => unawaited(widget.openUrl(data.url)),
        'style' => _toggleStyle(),
        'up' =>
          idx > 0
              ? unawaited(
                  moveRootBlock(
                    widget.editorState,
                    fromIndex: idx,
                    toIndex: idx - 1,
                  ),
                )
              : null,
        'down' =>
          idx >= 0 && idx < count - 1
              ? unawaited(
                  moveRootBlock(
                    widget.editorState,
                    fromIndex: idx,
                    toIndex: idx + 1,
                  ),
                )
              : null,
        'refresh' => unawaited(_refresh()),
        'text' => _convertToText(),
        'delete' => _deleteCard(),
        _ => null,
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'open', child: Text(l10n.editorLinkOpen)),
        PopupMenuItem(
          value: 'style',
          child: Text(
            data.isCompact
                ? l10n.editorLinkSwitchToLarge
                : l10n.editorLinkSwitchToCompact,
          ),
        ),
        if (idx > 0) PopupMenuItem(value: 'up', child: Text(l10n.actionMoveUp)),
        if (idx >= 0 && idx < count - 1)
          PopupMenuItem(value: 'down', child: Text(l10n.actionMoveDown)),
        PopupMenuItem(value: 'refresh', child: Text(l10n.editorLinkRefresh)),
        PopupMenuItem(value: 'text', child: Text(l10n.editorLinkToText)),
        PopupMenuItem(value: 'delete', child: Text(l10n.editorLinkDelete)),
      ],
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
    final box = _cardKey.currentContext?.findRenderObject();
    if (parentBox != null && box is RenderBox) {
      return [box.localToGlobal(Offset.zero, ancestor: parentBox) & box.size];
    }
    return parentBox == null ? const [] : [Offset.zero & parentBox.size];
  }

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) {
    final box = _cardKey.currentContext?.findRenderObject();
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

class _CompactLinkCardBody extends StatelessWidget {
  const _CompactLinkCardBody({
    required this.data,
    required this.refreshing,
    this.trailing,
  });

  final LinkCardData data;
  final bool refreshing;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    final thumb = data.imageUrl;
    final subtitle = data.isYouTube
        ? (data.author.isNotEmpty ? data.author : 'YouTube')
        : (data.siteName.isNotEmpty ? data.siteName : data.url);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        space.sm,
        space.sm,
        trailing == null ? space.sm : space.xs,
        space.sm,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(context.radius.sm),
            child: SizedBox(
              width: 76,
              height: 54,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (thumb != null && thumb.isNotEmpty)
                    Image.network(
                      thumb,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _ThumbnailFallback(
                        icon: data.isYouTube ? AppIcons.play : AppIcons.link,
                        iconSize: AppIconSize.standard,
                      ),
                    )
                  else
                    _ThumbnailFallback(
                      icon: data.isYouTube ? AppIcons.play : AppIcons.link,
                      iconSize: AppIconSize.standard,
                    ),
                  if (data.isYouTube)
                    Center(
                      child: Container(
                        padding: EdgeInsets.all(space.xs),
                        decoration: BoxDecoration(
                          color: colors.scrim.withValues(alpha: 0.65),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          AppIcons.play,
                          size: AppIconSize.meta,
                          color: colors.onInverseSurface,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(width: space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
                SizedBox(height: space.xs),
                Row(
                  children: [
                    Icon(
                      data.isYouTube ? AppIcons.play : AppIcons.link,
                      size: AppIconSize.meta,
                      color: colors.onSurfaceVariant,
                    ),
                    SizedBox(width: space.xs),
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (refreshing)
            Padding(
              padding: EdgeInsets.all(space.sm),
              child: const SizedBox(
                width: AppIconSize.meta,
                height: AppIconSize.meta,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            ?trailing,
        ],
      ),
    );
  }
}

class _YouTubeCardBody extends StatelessWidget {
  const _YouTubeCardBody({
    required this.data,
    required this.refreshing,
    this.trailing,
  });

  final LinkCardData data;
  final bool refreshing;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    final thumb = data.imageUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (thumb != null && thumb.isNotEmpty)
                Image.network(
                  thumb,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const _ThumbnailFallback(icon: AppIcons.play),
                )
              else
                const _ThumbnailFallback(icon: AppIcons.play),
              ColoredBox(color: colors.scrim.withValues(alpha: 0.28)),
              Center(
                child: Container(
                  padding: EdgeInsets.all(space.md),
                  decoration: BoxDecoration(
                    color: colors.scrim.withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    AppIcons.play,
                    size: AppIconSize.action,
                    color: colors.onInverseSurface,
                  ),
                ),
              ),
              Positioned(
                left: space.sm,
                bottom: space.sm,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: space.sm,
                    vertical: space.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.scrim.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(context.radius.sm),
                  ),
                  child: Text(
                    'YouTube',
                    style: context.text.labelSmall?.copyWith(
                      color: colors.onInverseSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            space.md,
            space.sm,
            trailing == null ? space.md : space.xs,
            space.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                    SizedBox(height: space.xs),
                    Row(
                      children: [
                        Icon(
                          AppIcons.externalLink,
                          size: AppIconSize.meta,
                          color: colors.onSurfaceVariant,
                        ),
                        SizedBox(width: space.xs),
                        Expanded(
                          child: Text(
                            data.author.isNotEmpty ? data.author : 'YouTube',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (refreshing)
                Padding(
                  padding: EdgeInsets.all(space.sm),
                  child: const SizedBox(
                    width: AppIconSize.meta,
                    height: AppIconSize.meta,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                ?trailing,
            ],
          ),
        ),
      ],
    );
  }
}

class _WebLargeCardBody extends StatelessWidget {
  const _WebLargeCardBody({
    required this.data,
    required this.refreshing,
    this.trailing,
  });

  final LinkCardData data;
  final bool refreshing;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    final thumb = data.imageUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (thumb != null && thumb.isNotEmpty)
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.network(
              thumb,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const _ThumbnailFallback(icon: AppIcons.link),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            space.md,
            space.md,
            trailing == null ? space.md : space.xs,
            space.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                    if (data.description.isNotEmpty) ...[
                      SizedBox(height: space.xs),
                      Text(
                        data.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    SizedBox(height: space.sm),
                    Row(
                      children: [
                        Icon(
                          AppIcons.link,
                          size: AppIconSize.meta,
                          color: colors.primary,
                        ),
                        SizedBox(width: space.xs),
                        Expanded(
                          child: Text(
                            data.siteName.isNotEmpty ? data.siteName : data.url,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (refreshing)
                Padding(
                  padding: EdgeInsets.all(space.sm),
                  child: const SizedBox(
                    width: AppIconSize.meta,
                    height: AppIconSize.meta,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                ?trailing,
            ],
          ),
        ),
      ],
    );
  }
}

class _ThumbnailFallback extends StatelessWidget {
  const _ThumbnailFallback({
    required this.icon,
    this.iconSize = AppIconSize.feature,
  });

  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Center(
        child: Icon(icon, size: iconSize, color: colors.onSurfaceVariant),
      ),
    );
  }
}
