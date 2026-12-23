import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/mobile/app_drawer.dart';
import 'package:my_cadence/mobile/cadence_navigation_bar.dart';

import '../helpers/pump_app.dart';

Finder appBarTitle(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

void main() {
  testWidgets(
    'abre em Tarefas, com o dia no topo, com as 4 abas e o botão de criar',
    (tester) async {
      await pumpApp(tester);

      expect(appBarTitle('Tarefas'), findsOneWidget);
      expect(appBarTitle('Seg, 23 nov'), findsOneWidget);
      expect(find.byTooltip('Nova tarefa'), findsOneWidget);
      for (final label in ['Tarefas', 'Agenda', 'Pomodoro', 'Métricas']) {
        expect(
          find.descendant(
            of: find.byType(CadenceNavigationBar),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('troca de aba pela barra de navegação', (tester) async {
    await pumpApp(tester);

    for (final label in ['Agenda', 'Pomodoro', 'Métricas', 'Tarefas']) {
      await tester.tap(
        find.descendant(
          of: find.byType(CadenceNavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      // A Agenda mostra o mês no título.
      final title = label == 'Agenda' ? 'Novembro' : label;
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
      expect(appBarTitle('Tarefas'), findsOneWidget);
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
    expect(appBarTitle('Tarefas'), findsOneWidget);
  });

  testWidgets('usa pt_BR e tem tema claro e escuro', (tester) async {
    await pumpApp(tester);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.locale, const Locale('pt', 'BR'));
    expect(app.theme!.colorScheme.brightness, Brightness.light);
    expect(app.darkTheme!.colorScheme.brightness, Brightness.dark);
  });
}
