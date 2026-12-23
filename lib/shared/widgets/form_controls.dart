import 'package:flutter/material.dart';

import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../core/dates.dart';

/// Controles de formulário alinhados: todos ocupam a largura inteira e as
/// linhas têm a mesma altura, para nada mudar de lugar ao escolher.

/// Apaga e desliga o que não vale agora, sem tirar da tela.
class Dimmed extends StatelessWidget {
  const Dimmed({required this.dimmed, required this.child, super.key});

  final bool dimmed;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: dimmed,
    child: Opacity(opacity: dimmed ? 0.4 : 1, child: child),
  );
}

/// Opções lado a lado, todas com a mesma largura.
class SegmentRow<T> extends StatelessWidget {
  const SegmentRow({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surfaceContainer,
      borderRadius: context.radius.lgAll,
      child: Padding(
        padding: EdgeInsets.all(context.space.xs),
        child: Row(
          children: [
            for (final (value, label) in options)
              Expanded(
                child: _Toggle(
                  label: label,
                  on: value == selected,
                  height: 44,
                  background: value == selected
                      ? colors.surfaceContainerHighest
                      : null,
                  foreground: value == selected
                      ? colors.onSurface
                      : colors.onSurfaceVariant,
                  onTap: () => onSelected(value),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Os sete dias da semana, com a mesma largura.
class WeekdayRow extends StatelessWidget {
  const WeekdayRow({required this.selected, required this.onToggle, super.key});

  /// Dias marcados (1 = segunda … 7 = domingo).
  final Set<int> selected;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final names = weekdaysShortFor(context.lang);
    return Row(
      children: [
        for (var day = 1; day <= 7; day++) ...[
          if (day > 1) SizedBox(width: context.space.xs),
          Expanded(
            child: _Toggle(
              label: names[day - 1],
              on: selected.contains(day),
              height: 48,
              background: selected.contains(day)
                  ? colors.primary
                  : colors.surfaceContainerHigh,
              foreground: selected.contains(day)
                  ? colors.onPrimary
                  : colors.onSurface,
              onTap: () => onToggle(day),
            ),
          ),
        ],
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.on,
    required this.height,
    required this.foreground,
    required this.onTap,
    this.background,
  });

  final String label;
  final bool on;
  final double height;
  final Color? background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    child: Material(
      type: background == null
          ? MaterialType.transparency
          : MaterialType.canvas,
      color: background,
      borderRadius: context.radius.mdAll,
      child: InkWell(
        borderRadius: context.radius.mdAll,
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: context.text.titleSmall!.copyWith(color: foreground),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Linha de altura fixa com um traço embaixo; base das linhas daqui.
class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 56),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.colors.outlineVariant),
        ),
      ),
      child: child,
    ),
  );
}

/// Opção de uma lista: marcador à esquerda, nome e um detalhe à direita.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.detail,
    this.multiple = false,
    this.dotColor,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Texto à direita (a data, a hora do aviso).
  final String? detail;

  /// `true` = dá para marcar várias (marcador quadrado).
  final bool multiple;

  /// Bolinha da cor da tag.
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: !multiple,
      child: _FieldRow(
        onTap: onTap,
        child: Row(
          children: [
            CheckMark(selected: selected, round: !multiple),
            SizedBox(width: space.md),
            if (dotColor != null) ...[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: space.sm),
            ],
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: selected
                    ? context.text.titleMedium
                    : context.text.bodyLarge,
              ),
            ),
            if (detail != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 168),
                child: Text(
                  detail!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyLarge!.tabular.copyWith(
                    color: selected
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Marcador de 24 dp: redondo (uma opção) ou quadrado (várias, concluir).
class CheckMark extends StatelessWidget {
  const CheckMark({
    required this.selected,
    this.round = false,
    this.color,
    super.key,
  });

  final bool selected;
  final bool round;

  /// Cor do contorno e do fundo (padrão: contorno neutro, fundo de destaque).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedContainer(
      duration: context.motion.fast,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: selected ? color ?? colors.primary : null,
        border: Border.all(
          width: 2,
          color: selected ? color ?? colors.primary : color ?? colors.outline,
        ),
        borderRadius: round ? context.radius.pillAll : context.radius.smAll,
      ),
      child: selected
          ? Icon(
              AppIcons.check,
              size: AppIconSize.meta,
              color: color == null ? colors.onPrimary : colors.surface,
            )
          : null,
    );
  }
}

/// "Começa   −  15:00  +": o valor fica sempre na mesma coluna.
class StepperRow extends StatelessWidget {
  const StepperRow({
    required this.label,
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
    this.onTapValue,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  /// Tocar no valor (abre o relógio, por exemplo).
  final VoidCallback? onTapValue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    Widget button(IconData icon, String tooltip, VoidCallback? onPressed) =>
        IconButton(
          tooltip: '$tooltip: $label',
          onPressed: onPressed,
          icon: Icon(icon, size: AppIconSize.standard),
          style: IconButton.styleFrom(
            fixedSize: const Size(48, 44),
            backgroundColor: colors.surfaceContainerHigh,
            disabledBackgroundColor: colors.surfaceContainer,
            foregroundColor: colors.onSurface,
            shape: RoundedRectangleBorder(borderRadius: context.radius.mdAll),
          ),
        );
    return _FieldRow(
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.text.bodyLarge)),
          button(AppIcons.remove, l10n.actionDecrease, onDecrease),
          InkWell(
            onTap: onTapValue,
            borderRadius: context.radius.mdAll,
            child: SizedBox(
              width: 104,
              height: 44,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: context.text.titleMedium!.tabular),
                ),
              ),
            ),
          ),
          button(AppIcons.add, l10n.actionIncrease, onIncrease),
        ],
      ),
    );
  }
}

/// Liga/desliga com uma linha de explicação.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    required this.label,
    required this.detail,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: _FieldRow(
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.text.bodyLarge),
                Text(
                  detail,
                  style: context.text.bodySmall!.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    ),
  );
}

/// Campo da tarefa na grade rápida: ícone em cima, valor embaixo.
class FieldTile extends StatelessWidget {
  const FieldTile({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;

  /// Já tem valor (destaca o ícone e o texto).
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: context.radius.lgAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: context.radius.lgAll,
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: EdgeInsets.all(context.space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                icon,
                size: AppIconSize.standard,
                color: active ? colors.primary : colors.onSurfaceVariant,
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleSmall!.copyWith(
                  color: active ? colors.onSurface : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Campo da tarefa na lista de detalhes: ícone, nome e valor à direita.
class FieldValueRow extends StatelessWidget {
  const FieldValueRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final space = context.space;
    return _FieldRow(
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            icon,
            size: AppIconSize.standard,
            color: colors.onSurfaceVariant,
          ),
          SizedBox(width: space.md),
          // Com letra grande no aparelho, o rótulo cede espaço ao valor.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyLarge,
            ),
          ),
          SizedBox(width: space.md),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: context.text.titleMedium!.copyWith(
                color: active ? colors.primary : colors.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(width: space.xs),
          Icon(
            AppIcons.chevronRight,
            size: AppIconSize.standard,
            color: colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
