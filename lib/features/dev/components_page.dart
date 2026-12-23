import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../shared/widgets/appearance_badge.dart';
import '../../shared/widgets/bar_chart.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/form_controls.dart';
import '../../shared/widgets/insight_card.dart';
import '../../shared/widgets/metric_tiles.dart';
import '../../shared/widgets/occurrence_strip.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/share_row.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entry.dart';
import '../../shared/widgets/tab_scaffold.dart';

/// Catálogo dos componentes compartilhados (só em debug): tipografia, paleta,
/// ícones, botões, campos e estados, no tema claro ou escuro.
class ComponentsPage extends StatefulWidget {
  const ComponentsPage({super.key});

  @override
  State<ComponentsPage> createState() => _ComponentsPageState();
}

class _ComponentsPageState extends State<ComponentsPage> {
  Brightness? _brightness;

  @override
  Widget build(BuildContext context) {
    final brightness = _brightness ?? Theme.of(context).brightness;
    return Theme(
      data: buildTheme(brightness),
      child: Builder(
        builder: (context) => ListPage(
          title: 'Componentes',
          actions: [
            IconButton(
              tooltip: brightness == Brightness.dark
                  ? 'Tema claro'
                  : 'Tema escuro',
              icon: Icon(
                brightness == Brightness.dark ? AppIcons.today : AppIcons.read,
              ),
              onPressed: () => setState(
                () => _brightness = brightness == Brightness.dark
                    ? Brightness.light
                    : Brightness.dark,
              ),
            ),
          ],
          children: const [
            _Section('Tipografia', child: _Typography()),
            _Section('Paleta', child: _Palette()),
            _Section('Ícones', child: _Icons()),
            _Section('Botões', child: _Buttons()),
            _Section('Campos e chips', child: _Fields()),
            _Section('Lista', child: _ListDemo()),
            _Section(
              'Proporção',
              child: Column(
                children: [
                  ShareRow(label: 'Estudos', value: '3 h', fraction: 1),
                  ShareRow(label: 'Inglês', value: '1 h 30 min', fraction: 0.5),
                ],
              ),
            ),
            _Section('Carregando', child: _Skeletons()),
            _Section('Vazio', child: _EmptyDemo()),
            _Section('Avisos', child: _Overlays()),
            _Section('Campos da tarefa', child: _FormControlsDemo()),
            _Section('Linhas', child: _LinkRowsDemo()),
            _Section('Card que conversa', child: _InsightDemo()),
            _Section('Dias da rotina', child: _OccurrenceStripDemo()),
            _Section('Barras', child: _BarChartDemo()),
          ],
        ),
      ),
    );
  }
}

class _OccurrenceStripDemo extends StatelessWidget {
  const _OccurrenceStripDemo();

  @override
  Widget build(BuildContext context) => OccurrenceStrip(
    days: [
      for (var d = 16; d <= 22; d++)
        (day: DateTime(2026, 11, d), done: d.isEven),
    ],
  );
}

class _InsightDemo extends StatelessWidget {
  const _InsightDemo();

  @override
  Widget build(BuildContext context) => Column(
    spacing: context.space.sm,
    children: [
      MetricTiles([
        (value: '6 h 20 min', label: 'Foco', color: null),
        (value: '12', label: 'Feitas', color: null),
        (value: '3', label: 'Não feitas', color: context.palette.danger.strong),
      ]),
      InsightCard(
        title: 'Sua semana até aqui',
        lines: const [
          'Você focou 6 h 20 min, 1 h 10 min a mais que na semana passada.',
          'Quem puxou foi Trabalho, com 3 h 50 min.',
        ],
        onMore: () {},
      ),
      InsightCard(
        behind: true,
        title: 'O que ficou para trás',
        lines: const [
          '3 de 9 tarefas previstas até aqui ficaram sem fazer.',
          'Você deixou de fazer tarefas de Trabalho (2 de 5).',
        ],
        actionLabel: 'Reagendar',
        onAction: () {},
      ),
    ],
  );
}

class _LinkRowsDemo extends StatelessWidget {
  const _LinkRowsDemo();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      LinkRow(
        icon: AppIcons.pomodoro,
        label: 'Com valor',
        detail: '25 min de foco, 5 de pausa',
        onTap: () {},
      ),
      LinkRow(
        leading: const AppearanceBadge(colorKey: 'violeta', icon: AppIcons.tag),
        label: 'Com selo e ação',
        trailing: TextButton(onPressed: () {}, child: const Text('Ação')),
      ),
      SwitchRow(label: 'Liga e desliga', value: true, onChanged: (_) {}),
      StepperRow.number(
        label: 'Número',
        value: 25,
        min: 0,
        max: 60,
        step: 5,
        format: (v) => '$v min',
        onChanged: (_) {},
      ),
    ],
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: context.space.xxl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.text.titleLarge),
        SizedBox(height: context.space.md),
        child,
      ],
    ),
  );
}

class _Typography extends StatelessWidget {
  const _Typography();

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final type = context.type;
    final styles = <(String, TextStyle)>[
      ('Headline', t.headlineMedium!),
      ('Título grande', t.titleLarge!),
      ('Título', t.titleMedium!),
      ('Corpo', t.bodyLarge!),
      ('Apoio', t.bodySmall!),
      ('Rótulo', t.labelMedium!),
      ('Seção', type.section),
      ('1 h 05 min', type.metric),
      ('25:00', type.timer),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, style) in styles)
          Padding(
            padding: EdgeInsets.only(bottom: context.space.sm),
            child: Text(label, style: style),
          ),
      ],
    );
  }
}

class _Palette extends StatelessWidget {
  const _Palette();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Wrap(
      spacing: context.space.sm,
      runSpacing: context.space.sm,
      children: [
        for (final key in PaletteKey.values)
          Container(
            width: 100,
            padding: EdgeInsets.all(context.space.sm),
            decoration: BoxDecoration(
              color: palette.of(key).tint,
              borderRadius: context.radius.mdAll,
              border: Border(
                left: BorderSide(color: palette.of(key).strong, width: 4),
              ),
            ),
            child: Text(
              key.label,
              style: context.text.labelMedium!.copyWith(
                color: palette.of(key).onTint,
              ),
            ),
          ),
      ],
    );
  }
}

class _Icons extends StatelessWidget {
  const _Icons();

  static const _all = <(String, IconData)>[
    ('hoje', AppIcons.today),
    ('tarefas', AppIcons.tasks),
    ('agenda', AppIcons.agenda),
    ('métricas', AppIcons.stats),
    ('ajustes', AppIcons.settings),
    ('adicionar', AppIcons.add),
    ('editar', AppIcons.edit),
    ('excluir', AppIcons.delete),
    ('desfazer', AppIcons.undo),
    ('buscar', AppIcons.search),
    ('filtrar', AppIcons.filter),
    ('concluir', AppIcons.done),
    ('data', AppIcons.date),
    ('hora', AppIcons.time),
    ('repetir', AppIcons.repeat),
    ('alarme', AppIcons.alarm),
    ('prioridade', AppIcons.priority),
    ('tag', AppIcons.tag),
    ('subtarefa', AppIcons.subtask),
    ('pomodoro', AppIcons.pomodoro),
    ('pausa', AppIcons.breakTime),
    ('importar', AppIcons.import),
    ('exportar', AppIcons.export),
    ('vínculo', AppIcons.link),
    ('mais', AppIcons.more),
    ('sequência', AppIcons.streak),
  ];

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: context.space.xs,
    runSpacing: context.space.md,
    children: [
      for (final (name, icon) in _all)
        SizedBox(
          width: 72,
          child: Column(
            children: [
              Icon(icon, size: AppIconSize.action),
              SizedBox(height: context.space.xs),
              Text(name, style: context.text.labelSmall),
            ],
          ),
        ),
    ],
  );
}

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: context.space.sm,
    runSpacing: context.space.sm,
    children: [
      FilledButton(onPressed: () {}, child: const Text('Principal')),
      FilledButton.tonal(onPressed: () {}, child: const Text('Secundário')),
      TextButton(onPressed: () {}, child: const Text('Terciário')),
      OutlinedButton(onPressed: () {}, child: const Text('Contorno')),
      FilledButton.icon(
        onPressed: () {},
        icon: const Icon(AppIcons.play),
        label: const Text('Iniciar'),
      ),
      IconButton(
        tooltip: 'Editar',
        onPressed: () {},
        icon: const Icon(AppIcons.edit),
      ),
      FloatingActionButton(
        heroTag: null,
        tooltip: 'Adicionar',
        onPressed: () {},
        child: const Icon(AppIcons.add),
      ),
    ],
  );
}

class _Fields extends StatelessWidget {
  const _Fields();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const TextField(
        decoration: InputDecoration(
          labelText: 'Título',
          hintText: 'O que precisa ser feito?',
        ),
      ),
      SizedBox(height: context.space.md),
      Wrap(
        spacing: context.space.sm,
        children: [
          const Chip(avatar: Icon(AppIcons.tag), label: Text('Faculdade')),
          FilterChip(
            selected: true,
            onSelected: (_) {},
            label: const Text('Selecionado'),
          ),
          ActionChip(
            avatar: const Icon(AppIcons.date),
            onPressed: () {},
            label: const Text('Amanhã'),
          ),
        ],
      ),
      SizedBox(height: context.space.md),
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 0, label: Text('Dia')),
          ButtonSegment(value: 1, label: Text('Semana')),
          ButtonSegment(value: 2, label: Text('Mês')),
        ],
        selected: const {1},
        onSelectionChanged: (_) {},
      ),
    ],
  );
}

class _ListDemo extends StatelessWidget {
  const _ListDemo();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, title) in ['Estudar', 'Correr', 'Reunião'].indexed)
        StaggeredEntry(
          index: i,
          child: Pressable(
            child: ListTile(
              leading: const Icon(AppIcons.task),
              title: Text(title),
              subtitle: const Text('Hoje, 14:00'),
              trailing: const Icon(AppIcons.more),
              onTap: () {},
            ),
          ),
        ),
    ],
  );
}

class _Skeletons extends StatelessWidget {
  const _Skeletons();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 180, child: SkeletonList(items: 3));
}

class _EmptyDemo extends StatelessWidget {
  const _EmptyDemo();

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: AppIcons.today,
    message: 'Nenhuma tarefa para hoje.',
    action: FilledButton.tonal(onPressed: () {}, child: const Text('Criar')),
  );
}

class _Overlays extends StatelessWidget {
  const _Overlays();

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: context.space.sm,
    children: [
      OutlinedButton(
        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Tarefa excluída.'),
            action: SnackBarAction(label: 'Desfazer', onPressed: () {}),
          ),
        ),
        child: const Text('SnackBar'),
      ),
      OutlinedButton(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Excluir tarefa?'),
            content: const Text('As subtarefas também serão excluídas.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Excluir'),
              ),
            ],
          ),
        ),
        child: const Text('Diálogo'),
      ),
      OutlinedButton(
        onPressed: () => showModalBottomSheet<void>(
          useRootNavigator: true,
          context: context,
          builder: (context) => Padding(
            padding: EdgeInsets.all(context.space.xl),
            child: const Text('Folha inferior com alça.'),
          ),
        ),
        child: const Text('Folha'),
      ),
    ],
  );
}

class _BarChartDemo extends StatelessWidget {
  const _BarChartDemo();

  @override
  Widget build(BuildContext context) => SimpleBarChart(
    bars: const [
      (value: 95, label: 'seg', semantics: 'seg: 1 h 35 min'),
      (value: 125, label: 'ter', semantics: 'ter: 2 h 05 min'),
      (value: 60, label: 'qua', semantics: 'qua: 1 h'),
      (value: 0, label: 'qui', semantics: 'qui: 0 min'),
    ],
    goal: 120,
    selected: null,
    onSelect: (_) {},
  );
}

class _FormControlsDemo extends StatelessWidget {
  const _FormControlsDemo();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SegmentRow<int>(
        options: const [(0, 'Não repete'), (1, 'Todo dia'), (2, 'Alguns dias')],
        selected: 2,
        onSelected: (_) {},
      ),
      SizedBox(height: context.space.md),
      WeekdayRow(selected: const {1, 3, 5}, onToggle: (_) {}),
      SizedBox(height: context.space.sm),
      ChoiceRow(
        label: 'Hoje',
        detail: 'ter, 24 nov',
        selected: true,
        onTap: () {},
      ),
      ChoiceRow(
        label: '15 min antes',
        detail: '14:45',
        multiple: true,
        selected: true,
        onTap: () {},
      ),
      StepperRow(
        label: 'Começa',
        value: '15:00',
        onDecrease: () {},
        onIncrease: () {},
      ),
      SwitchRow(
        label: 'Dia inteiro',
        detail: 'Sem hora marcada',
        value: true,
        onChanged: (_) {},
      ),
      SizedBox(height: context.space.md),
      ToggleGrid<int>(
        columns: 3,
        options: const [
          (value: 0, label: 'Prazo', dot: null),
          (value: 1, label: 'Título', dot: null),
          (value: 2, label: 'Manual', dot: null),
        ],
        selected: const {1},
        onToggle: (_) {},
      ),
      FieldValueRow(
        icon: AppIcons.repeat,
        label: 'Repetir',
        value: 'Seg, qua e sex',
        active: true,
        onTap: () {},
      ),
      SizedBox(height: context.space.md),
      Row(
        children: [
          Expanded(
            child: FieldTile(
              icon: AppIcons.date,
              label: 'Hoje, 15:00',
              active: true,
              onTap: () {},
            ),
          ),
          SizedBox(width: context.space.sm),
          Expanded(
            child: FieldTile(
              icon: AppIcons.notification,
              label: 'Lembrar',
              active: false,
              onTap: () {},
            ),
          ),
        ],
      ),
    ],
  );
}
