import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/shared/widgets/app_drawer.dart';
import 'package:my_cadence/shared/widgets/cadence_navigation_bar.dart';

import '../helpers/pump_app.dart';

Finder appBarTitle(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

void main() {
  testWidgets('abre na aba Hoje com as 4 abas e o botão de criar', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(appBarTitle('Segunda'), findsOneWidget);
    expect(find.byTooltip('Nova tarefa'), findsOneWidget);
    for (final label in ['Hoje', 'Tarefas', 'Agenda', 'Métricas']) {
      expect(
        find.descendant(
          of: find.byType(CadenceNavigationBar),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('troca de aba pela barra de navegação', (tester) async {
    await pumpApp(tester);

    for (final label in ['Tarefas', 'Agenda', 'Métricas', 'Hoje']) {
      await tester.tap(
        find.descendant(
          of: find.byType(CadenceNavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      // A Agenda mostra o mês no título e Hoje, o dia da semana.
      final title = switch (label) {
        'Agenda' => 'Novembro',
        'Hoje' => 'Segunda',
        _ => label,
      };
      expect(appBarTitle(title), findsOneWidget);
    }
  });

  testWidgets('menu lateral abre Lixeira e Ajustes', (tester) async {
    await pumpApp(tester);

    for (final label in ['Lixeira', 'Ajustes']) {
      await tester.tap(find.byTooltip('Abrir menu de navegação'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(appBarTitle(label), findsOneWidget);

      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(appBarTitle('Segunda'), findsOneWidget);
    }
  });

  testWidgets('menu lateral cobre a barra e fecha com o voltar', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Abrir menu de navegação'));
    await tester.pumpAndSettle();
    final drawer = find.byType(AppDrawer);
    expect(tester.getSize(drawer).height, 720);
    expect(find.text('Conectar conta'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(drawer, findsNothing);
    expect(appBarTitle('Segunda'), findsOneWidget);
  });

  testWidgets('usa pt_BR e tem tema claro e escuro', (tester) async {
    await pumpApp(tester);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.locale, const Locale('pt', 'BR'));
    expect(app.theme!.colorScheme.brightness, Brightness.light);
    expect(app.darkTheme!.colorScheme.brightness, Brightness.dark);
  });
}
