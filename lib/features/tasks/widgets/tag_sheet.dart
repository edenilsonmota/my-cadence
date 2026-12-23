import 'package:flutter/material.dart';

import '../../../app/l10n/l10n.dart';
import '../../../app/theme/app_theme.dart';
import '../tags_logic.dart';

typedef TagFormResult = ({String name, String colorKey});

/// Folha para criar ou editar uma tag (nome e cor).
///
/// Quando [initialName] é nulo, cria uma nova tag; caso contrário, edita.
Future<TagFormResult?> showTagSheet(
  BuildContext context, {
  String? initialName,
  String? initialColorKey,
  Iterable<String> existingNames = const [],
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<TagFormResult>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (_) => _TagSheet(
      initialName: initialName,
      initialColorKey: initialColorKey,
      existingNames: existingNames,
    ),
  );
}

class _TagSheet extends StatefulWidget {
  const _TagSheet({
    required this.initialName,
    required this.initialColorKey,
    required this.existingNames,
  });

  final String? initialName;
  final String? initialColorKey;
  final Iterable<String> existingNames;

  @override
  State<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends State<_TagSheet> {
  late final _name = TextEditingController(text: widget.initialName ?? '');
  late PaletteKey _color =
      PaletteKey.tryParse(widget.initialColorKey) ?? PaletteKey.azul;
  late final Set<String> _taken = {
    for (final name in widget.existingNames) normalizeTagName(name),
  };

  bool get _isEditing => widget.initialName != null;

  bool get _isDuplicate {
    final normalized = normalizeTagName(_name.text);
    return normalized.isNotEmpty && _taken.contains(normalized);
  }

  bool get _canSubmit => _name.text.trim().isNotEmpty && !_isDuplicate;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_canSubmit) return;
    Navigator.of(context).pop((name: _name.text.trim(), colorKey: _color.name));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final space = context.space;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          space.page,
          0,
          space.page,
          space.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? l10n.tagEdit : l10n.tagNew,
              style: context.text.headlineSmall,
            ),
            SizedBox(height: space.lg),
            TextField(
              controller: _name,
              autofocus: !_isEditing,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l10n.reviewNameLabel,
                errorText: _isDuplicate ? l10n.tagDuplicateError : null,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
            ),
            SizedBox(height: space.lg),
            _Swatches(
              selected: _color,
              onPick: (key) => setState(() => _color = key),
            ),
            SizedBox(height: space.xl),
            FilledButton(
              onPressed: _canSubmit ? _submit : null,
              child: Text(_isEditing ? l10n.actionSave : l10n.actionCreate),
            ),
          ],
        ),
      ),
    );
  }
}

/// As 12 cores em duas linhas de seis, todas do mesmo tamanho.
class _Swatches extends StatelessWidget {
  const _Swatches({required this.selected, required this.onPick});

  static const _perRow = 6;

  final PaletteKey selected;
  final ValueChanged<PaletteKey> onPick;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < PaletteKey.values.length; i += _perRow)
        Row(
          children: [
            for (final key in PaletteKey.values.skip(i).take(_perRow))
              Expanded(child: _swatch(context, key)),
          ],
        ),
    ],
  );

  Widget _swatch(BuildContext context, PaletteKey key) => Semantics(
    button: true,
    selected: key == selected,
    label: key.label,
    child: InkResponse(
      onTap: () => onPick(key),
      child: SizedBox(
        height: 52,
        child: Center(
          child: CircleAvatar(
            radius: 18,
            backgroundColor: context.palette.of(key).strong,
            child: key == selected
                ? Icon(
                    AppIcons.check,
                    color: context.colors.surface,
                    size: AppIconSize.standard,
                  )
                : null,
          ),
        ),
      ),
    ),
  );
}
