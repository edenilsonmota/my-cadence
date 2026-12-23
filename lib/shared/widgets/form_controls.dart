import 'dart:math' as math;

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

/// Opções em colunas da mesma largura (filtros): o marcado fica cheio. Uma só
/// ou várias, conforme [multiple].
class ToggleGrid<T> extends StatelessWidget {
  const ToggleGrid({
    required this.options,
    required this.selected,
    required this.onToggle,
    required this.columns,
    this.multiple = true,
    super.key,
  });

  /// `dot`: bolinha da cor da tag.
  final List<({T value, String label, Color? dot})> options;
  final Set<T> selected;
  final ValueChanged<T> onToggle;
  final int columns;
  final bool multiple;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gap = context.space.sm;
    Widget cell(({T value, String label, Color? dot}) o) {
      final on = selected.contains(o.value);
      return Semantics(
        inMutuallyExclusiveGroup: !multiple,
        child: _Toggle(
          label: o.label,
          on: on,
          height: 48,
          dot: o.dot,
          background: on ? colors.primary : colors.surfaceContainerHigh,
          foreground: on ? colors.onPrimary : colors.onSurface,
          onTap: () => onToggle(o.value),
        ),
      );
    }

    return Column(
      children: [
        for (var row = 0; row < options.length; row += columns) ...[
          if (row > 0) SizedBox(height: gap),
          Row(
            children: [
              for (var i = row; i < row + columns; i++) ...[
                if (i > row) SizedBox(width: gap),
                Expanded(
                  child: i < options.length
                      ? cell(options[i])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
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
    this.dot,
  });

  final String label;

  /// Bolinha antes do nome, que então fica à esquerda.
  final Color? dot;
  final bool on;
  final double height;
  final Color? background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = Text(
      label,
      maxLines: 1,
      overflow: dot == null ? null : TextOverflow.ellipsis,
      style: context.text.titleSmall!.copyWith(color: foreground),
    );
    return Semantics(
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
            child: dot == null
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.space.xs,
                      ),
                      child: FittedBox(fit: BoxFit.scaleDown, child: name),
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.symmetric(horizontal: context.space.md),
                    child: Row(
                      children: [
                        SizedBox.square(
                          dimension: AppIconSize.meta,
                          child: on
                              ? Icon(
                                  AppIcons.check,
                                  size: AppIconSize.meta,
                                  color: foreground,
                                )
                              : Center(
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: dot,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                        ),
                        SizedBox(width: context.space.sm),
                        Expanded(child: name),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Linha de altura fixa com um traço embaixo; base das linhas daqui.
class RowFrame extends StatelessWidget {
  const RowFrame({required this.child, this.onTap, super.key});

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
      child: RowFrame(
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

  /// Número com mínimo e máximo; anda de [step] em [step], sempre parando nos
  /// múltiplos (de 27, com passo 5, vai para 30 ou 25).
  StepperRow.number({
    required String label,
    required int value,
    required int min,
    required int max,
    required String Function(int) format,
    required ValueChanged<int> onChanged,
    int step = 1,
    Key? key,
  }) : this(
         key: key,
         label: label,
         value: format(value),
         onDecrease: value <= min
             ? null
             : () =>
                   onChanged(math.max(min, ((value / step).ceil() - 1) * step)),
         onIncrease: value >= max
             ? null
             : () => onChanged(math.min(max, (value ~/ step + 1) * step)),
       );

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
    return RowFrame(
      child: Row(
        children: [
          Expanded(child: _RowText(label: label)),
          SizedBox(width: context.space.sm),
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
    required this.value,
    required this.onChanged,
    this.detail,
    super.key,
  });

  final String label;
  final String? detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: RowFrame(
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          Expanded(
            child: _RowText(label: label, detail: detail),
          ),
          SizedBox(width: context.space.sm),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    ),
  );
}

/// Nome da linha e, embaixo, o valor atual ou a explicação.
class _RowText extends StatelessWidget {
  const _RowText({required this.label, this.detail, this.color});

  final String label;
  final String? detail;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: context.space.sm),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.bodyLarge!.copyWith(color: color)),
        if (detail != null)
          Text(
            detail!,
            style: context.text.bodyMedium!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
      ],
    ),
  );
}

/// Linha que abre algo: ícone, nome, o valor atual embaixo e uma seta (ou
/// [trailing]). Usada no menu, em Ajustes, Tags, Lixeira e na conta.
class LinkRow extends StatelessWidget {
  const LinkRow({
    required this.label,
    this.onTap,
    this.icon,
    this.leading,
    this.detail,
    this.trailing,
    this.color,
    this.iconColor,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  /// No lugar de [icon] (o selo da tag, por exemplo).
  final Widget? leading;
  final String? detail;

  /// No lugar da seta.
  final Widget? trailing;

  /// Cor do nome e do ícone (excluir, desconectar).
  final Color? color;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    final leading =
        this.leading ??
        (icon == null
            ? null
            : Icon(
                icon,
                size: AppIconSize.standard,
                color: iconColor ?? color ?? muted,
              ));
    return RowFrame(
      onTap: onTap,
      child: Row(
        children: [
          if (leading != null) ...[leading, SizedBox(width: context.space.lg)],
          Expanded(
            child: _RowText(label: label, detail: detail, color: color),
          ),
          if (trailing != null)
            trailing!
          else if (onTap != null)
            Icon(
              AppIcons.chevronRight,
              size: AppIconSize.standard,
              color: muted,
            ),
        ],
      ),
    );
  }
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
    return RowFrame(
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
