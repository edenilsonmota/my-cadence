import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import 'link_preview.dart';

/// Resultado da folha de inserção/edição de link.
typedef InsertLinkChoice = ({
  String url,
  String label,
  bool asCard,
  bool remove,
});

/// Folha para inserir um link (como card rico com prévia ou link no texto).
Future<InsertLinkChoice?> showInsertLinkSheet(
  BuildContext context, {
  String? initialUrl,
  String? initialLabel,
  bool hasSelection = false,
}) {
  return showModalBottomSheet<InsertLinkChoice>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _InsertLinkSheet(
      initialUrl: initialUrl,
      initialLabel: initialLabel,
      hasSelection: hasSelection,
    ),
  );
}

class _InsertLinkSheet extends StatefulWidget {
  const _InsertLinkSheet({
    this.initialUrl,
    this.initialLabel,
    required this.hasSelection,
  });

  final String? initialUrl;
  final String? initialLabel;
  final bool hasSelection;

  @override
  State<_InsertLinkSheet> createState() => _InsertLinkSheetState();
}

class _InsertLinkSheetState extends State<_InsertLinkSheet> {
  late final TextEditingController _url = TextEditingController(
    text: widget.initialUrl ?? '',
  );
  late final TextEditingController _label = TextEditingController(
    text: widget.initialLabel ?? '',
  );
  late bool _asCard = !widget.hasSelection;

  @override
  void dispose() {
    _url.dispose();
    _label.dispose();
    super.dispose();
  }

  void _submit() {
    final normalized = normalizeLinkUrl(_url.text);
    if (normalized == null) return;
    Navigator.of(context).pop((
      url: normalized.toString(),
      label: _label.text.trim(),
      asCard: !widget.hasSelection && _asCard,
      remove: false,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final space = context.space;
    final valid = normalizeLinkUrl(_url.text) != null;
    final isYouTube = extractYouTubeVideoId(_url.text) != null;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          space.page,
          0,
          space.page,
          space.lg + bottomInset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.editorLinkInsert,
                    style: context.text.titleLarge,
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
            SizedBox(height: space.md),
            TextField(
              controller: _url,
              autofocus: true,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.editorLinkUrl,
                prefixIcon: const Icon(AppIcons.link),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
            ),
            if (!widget.hasSelection) ...[
              SizedBox(height: space.md),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: true,
                    label: Text(l10n.editorLinkAsCard),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text(l10n.editorLinkAsText),
                  ),
                ],
                selected: {_asCard},
                onSelectionChanged: (s) => setState(() => _asCard = s.single),
              ),
              if (!_asCard) ...[
                SizedBox(height: space.md),
                TextField(
                  controller: _label,
                  decoration: InputDecoration(labelText: l10n.editorLinkLabel),
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ],
            SizedBox(height: space.lg),
            Row(
              children: [
                if (widget.hasSelection &&
                    (widget.initialUrl?.isNotEmpty ?? false)) ...[
                  OutlinedButton(
                    onPressed: () => Navigator.of(context)
                        .pop((url: '', label: '', asCard: false, remove: true)),
                    child: Text(l10n.editorLinkRemove),
                  ),
                  SizedBox(width: space.sm),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: valid ? _submit : null,
                    child: Text(l10n.actionInsert),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Bloco visual de link rico (capa 16:9 para YouTube ou card Open Graph para
/// outros endereços). Tocar abre o link no app/navegador externo.
class CadenceLinkCardBlockComponentBuilder extends BlockComponentBuilder {
  CadenceLinkCardBlockComponentBuilder({
    required this.editorState,
    required this.openUrl,
    required this.fetchPreview,
    super.configuration,
  });

  final EditorState editorState;
  final Future<bool> Function(String url) openUrl;
  final Future<LinkCardData> Function(String url) fetchPreview;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _CadenceLinkCardWidget(
      key: node.key,
      node: node,
      editorState: editorState,
      openUrl: openUrl,
      fetchPreview: fetchPreview,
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
    super.configuration = const BlockComponentConfiguration(),
  });

  final EditorState editorState;
  final Future<bool> Function(String url) openUrl;
  final Future<LinkCardData> Function(String url) fetchPreview;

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
      final fresh = await widget.fetchPreview(current.url);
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

  void _convertToText() {
    final data = LinkCardData.fromAttributes(node.attributes);
    final label = data.title.isEmpty ? data.url : data.title;
    if (widget.editorState.undoManager.undoStack.isNonEmpty) {
      widget.editorState.undoManager.undoStack.last.seal();
    }
    final path = node.path;
    final paragraph = paragraphNode(
      delta: Delta()
        ..insert(label, attributes: {AppFlowyRichTextKeys.href: data.url}),
    );
    final tx = widget.editorState.transaction
      ..deleteNode(node)
      ..insertNode(path, paragraph)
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

    final cardBody = data.isYouTube
        ? _YouTubeCardBody(
            data: data,
            refreshing: _refreshing,
            trailing: editable ? _buildMenu(context, data) : null,
          )
        : _WebCardBody(
            data: data,
            refreshing: _refreshing,
            trailing: editable ? _buildMenu(context, data) : null,
          );

    final widgetCard = Padding(
      key: _cardKey,
      padding: EdgeInsets.symmetric(vertical: space.sm),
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
    return PopupMenuButton<String>(
      tooltip: l10n.actionMoreOptions,
      icon: Icon(
        AppIcons.more,
        size: AppIconSize.standard,
        color: context.colors.onSurfaceVariant,
      ),
      onSelected: (value) => switch (value) {
        'open' => unawaited(widget.openUrl(data.url)),
        'refresh' => unawaited(_refresh()),
        'text' => _convertToText(),
        'delete' => _deleteCard(),
        _ => null,
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'open', child: Text(l10n.editorLinkOpen)),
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

class _WebCardBody extends StatelessWidget {
  const _WebCardBody({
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
    return Padding(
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
          if (thumb != null && thumb.isNotEmpty) ...[
            SizedBox(width: space.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(context.radius.sm),
              child: SizedBox(
                width: 72,
                height: 72,
                child: Image.network(
                  thumb,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const _ThumbnailFallback(icon: AppIcons.link),
                ),
              ),
            ),
          ],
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

class _ThumbnailFallback extends StatelessWidget {
  const _ThumbnailFallback({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Center(
        child: Icon(
          icon,
          size: AppIconSize.feature,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}
