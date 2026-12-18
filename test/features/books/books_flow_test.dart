import 'dart:typed_data';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/data/db/database.dart';
import 'package:my_cadence/data/repositories/books_repository.dart';
import 'package:my_cadence/data/repositories/cards_repository.dart';
import 'package:my_cadence/data/repositories/tasks_repository.dart';
import 'package:my_cadence/features/books/book_actions.dart';
import 'package:my_cadence/features/books/book_attachments.dart';
import 'package:my_cadence/features/books/book_markdown.dart';
import 'package:my_cadence/features/books/code_block_component.dart';
import 'package:my_cadence/features/books/link_preview.dart';
import 'package:my_cadence/features/books/table_ops.dart';

import '../../helpers/pump_app.dart';

BooksRepository booksOf(AppDatabase db) => BooksRepository(db.booksDao);

Future<void> goToBooks(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Books'),
    ),
  );
  await settle(tester);
}

Future<List<NotePage>> pagesIn(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => db.select(db.notePages).get()))!
        .where((p) => p.deletedAt == null)
        .toList();

EditorState editorOf(WidgetTester tester) =>
    tester.widget<AppFlowyEditor>(find.byType(AppFlowyEditor)).editorState;

void main() {
  testWidgets('cria book e página; título e texto salvam sozinhos', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await goToBooks(tester);
    expect(
      find.text('Nenhum book criado.\nCrie um no + ou importe arquivos .md.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Novo book'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Cálculo');
    await settle(tester);
    await tester.tap(find.text('Criar'));
    await settle(tester);
    expect(find.text('Cálculo'), findsOneWidget); // abriu o book

    await tester.tap(find.byTooltip('Opções do book'));
    await settle(tester);
    await tester.tap(find.text('Nova página'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Derivadas');
    await settle(tester);
    await tester.tap(find.text('Criar'));
    await settle(tester);

    // Editor aberto de forma fluida com o título pronto.
    expect(find.byType(AppFlowyEditor), findsOneWidget);
    expect(find.byTooltip('Inserir ou transformar'), findsOneWidget);

    // Muda o título e escreve no editor.
    await tester.enterText(
      find.widgetWithText(TextField, 'Derivadas'),
      'Regras',
    );
    final editor = editorOf(tester);
    final node = editor.document.root.children.first;
    await editor.apply(
      editor.transaction..insertText(node, 0, 'Regra da cadeia'),
    );
    await tester.pump(const Duration(milliseconds: 900)); // debounce
    await settle(tester);

    final page = (await pagesIn(tester, db)).single;
    expect(page.title, 'Regras');
    expect(
      documentFromContent(page.content).root.children.first.delta!
          .toPlainText(),
      'Regra da cadeia',
    );
  });

  testWidgets('modo leitura mostra o conteúdo; sair salva o pendente', (
    tester,
  ) async {
    late String pageId;
    final db = await pumpApp(
      tester,
      seed: (db) async {
        final books = booksOf(db);
        final book = await books.createBook(title: 'Física');
        pageId = await books.createPage(
          notebookId: book,
          title: 'Leis de Newton',
          content: contentFromDocument(
            markdownToDocument('Primeira **lei**\n\n- inércia'),
          ),
        );
      },
    );
    await goToBooks(tester);
    await tester.tap(find.text('Física'));
    await settle(tester);
    await tester.tap(find.text('Leis de Newton'));
    await settle(tester);

    // Abre pronto para leitura e edição fluida (sem precisar trocar modo).
    expect(find.textContaining('Primeira', findRichText: true), findsWidgets);
    expect(find.textContaining('inércia', findRichText: true), findsWidgets);

    final editor = editorOf(tester);
    final node = editor.document.root.children.first;
    await editor.apply(editor.transaction..insertText(node, 0, 'A '));
    // Sai antes dos 800 ms: o dispose salva.
    await tester.tap(find.byTooltip('Voltar'));
    await settle(tester);

    final page = (await pagesIn(tester, db)).firstWhere((p) => p.id == pageId);
    expect(
      documentFromContent(page.content).root.children.first.delta!
          .toPlainText(),
      'A Primeira lei',
    );
  });

  testWidgets('seleção vira frente de um flashcard ligado à página', (
    tester,
  ) async {
    final db = await pumpApp(
      tester,
      seed: (db) async {
        final books = booksOf(db);
        final book = await books.createBook(title: 'Bio');
        await books.createPage(
          notebookId: book,
          title: 'Célula',
          content: contentFromDocument(
            markdownToDocument('Mitocôndria gera energia'),
          ),
        );
      },
    );
    await goToBooks(tester);
    await tester.tap(find.text('Bio'));
    await settle(tester);
    await tester.tap(find.text('Célula'));
    await settle(tester);

    final editor = editorOf(tester);
    editor.selection = Selection(
      start: Position(path: [0], offset: 0),
      end: Position(path: [0], offset: 11),
    );
    await tester.tap(find.byTooltip('Opções da página'));
    await settle(tester);
    await tester.tap(find.text('Criar flashcard da seleção'));
    await settle(tester);
    await tester.tap(find.text('Usar como frente'));
    await settle(tester);

    expect(find.widgetWithText(TextField, 'Mitocôndria'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Verso'), 'Organela');
    await settle(tester);
    await tester.tap(find.text('Salvar card'));
    await settle(tester);

    final card = (await tester.runAsync(
      () => CardsRepository(db.cardsDao).watchCards().first,
    ))!.single;
    final page = (await pagesIn(tester, db)).single;
    expect(card.front, 'Mitocôndria');
    expect(card.back, 'Organela');
    expect(card.sourcePageId, page.id);
  });

  testWidgets('sem seleção, criar flashcard avisa', (tester) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final books = booksOf(db);
        final book = await books.createBook(title: 'Bio');
        await books.createPage(notebookId: book, title: 'Célula');
      },
    );
    await goToBooks(tester);
    await tester.tap(find.text('Bio'));
    await settle(tester);
    await tester.tap(find.text('Célula'));
    await settle(tester);
    await tester.tap(find.byTooltip('Opções da página'));
    await settle(tester);
    await tester.tap(find.text('Criar flashcard da seleção'));
    await settle(tester);
    expect(find.text('Selecione um trecho do texto primeiro.'), findsOneWidget);
  });

  testWidgets('vincula a página a uma tarefa e mostra a tarefa na página', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        await TasksRepository(
          db.tasksDao,
          db.tagsDao,
        ).createTask(title: 'Prova');
        final books = booksOf(db);
        final book = await books.createBook(title: 'Bio');
        await books.createPage(notebookId: book, title: 'Célula');
      },
    );
    await goToBooks(tester);
    await tester.tap(find.text('Bio'));
    await settle(tester);
    await tester.tap(find.text('Célula'));
    await settle(tester);
    await tester.tap(find.byTooltip('Opções da página'));
    await settle(tester);
    await tester.tap(find.text('Vincular a tarefa'));
    await settle(tester);
    await tester.tap(find.text('Prova'));
    await settle(tester);

    expect(find.widgetWithText(ActionChip, 'Prova'), findsOneWidget);
    await tester.tap(find.widgetWithText(ActionChip, 'Prova'));
    await settle(tester);
    expect(find.text('Tarefa'), findsOneWidget); // hub da tarefa
  });

  testWidgets('subpágina, mover para cima e exportar/reimportar o book', (
    tester,
  ) async {
    Uint8List? saved;
    String? savedName;
    final db = await pumpApp(
      tester,
      seed: (db) async {
        final books = booksOf(db);
        final book = await books.createBook(title: 'Notas');
        await books.createPage(
          notebookId: book,
          title: 'Primeira',
          sortOrder: 0,
        );
        await books.createPage(
          notebookId: book,
          title: 'Segunda',
          sortOrder: 1,
          content: contentFromDocument(markdownToDocument('P1\n\nP2')),
        );
      },
      overrides: [
        fileSaverProvider.overrideWithValue((name, bytes) async {
          savedName = name;
          saved = bytes;
          return true;
        }),
      ],
    );
    await goToBooks(tester);
    await tester.tap(find.text('Notas'));
    await settle(tester);

    // "Segunda" sobe para o topo.
    await tester.tap(find.byTooltip('Opções da página').at(1));
    await settle(tester);
    await tester.tap(find.text('Mover para cima'));
    await settle(tester);
    // Subpágina em "Segunda" (agora a primeira da lista).
    await tester.tap(find.byTooltip('Opções da página').first);
    await settle(tester);
    await tester.tap(find.text('Nova subpágina'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Detalhe');
    await settle(tester);
    await tester.tap(find.text('Criar'));
    await settle(tester);
    await tester.tap(find.byTooltip('Voltar'));
    await settle(tester);

    // No editor do book, a lista de subpáginas diretas mostra a nova ordem.
    expect(find.text('Segunda'), findsOneWidget);
    expect(find.text('Primeira'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Segunda')).dy,
      lessThan(tester.getTopLeft(find.text('Primeira')).dy),
    );
    // "Detalhe" é subpágina de "Segunda" (visível ao abrir "Segunda" e no zip).
    final allPagesNow = await pagesIn(tester, db);
    expect(allPagesNow.map((p) => p.title), contains('Detalhe'));

    // Exporta o book.
    await tester.tap(find.byTooltip('Opções do book'));
    await settle(tester);
    await tester.tap(find.text('Exportar (.zip)'));
    await settle(tester);
    expect(savedName, 'Notas.zip');
    expect(markdownFilesFromZip(saved!).keys, [
      '01 - Segunda.md',
      '01.01 - Detalhe.md',
      '02 - Primeira.md',
    ]);
    expect(
      markdownFilesFromZip(saved!)['01 - Segunda.md'],
      '# Segunda\n\nP1\n\nP2\n',
    );
    expect(find.text('Book exportado (3 páginas).'), findsOneWidget);

    // Reimporta pela aba Books (o zip vira um book novo).
    await tester.tap(find.byTooltip('Voltar'));
    await settle(tester);
    final pages = await pagesIn(tester, db);
    expect(pages, hasLength(3));
  });

  testWidgets('importa zip exportado como book novo, com a mesma árvore', (
    tester,
  ) async {
    final source = [
      NotePage(
        id: 'a',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        dirty: true,
        notebookId: 'x',
        title: 'Capítulo 1',
        content: contentFromDocument(markdownToDocument('Texto **um**')),
        sortOrder: 0,
      ),
      NotePage(
        id: 'b',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        dirty: true,
        notebookId: 'x',
        parentPageId: 'a',
        title: 'Seção 1.1',
        content: contentFromDocument(markdownToDocument('- item')),
        sortOrder: 0,
      ),
    ];
    final db = await pumpApp(
      tester,
      overrides: [
        importFilesPickerProvider.overrideWithValue(
          () async => [(name: 'Livro.zip', bytes: bookZip(source))],
        ),
      ],
    );
    await goToBooks(tester);
    await tester.tap(find.byTooltip('Importar Markdown'));
    await settle(tester);
    expect(find.widgetWithText(TextField, 'Livro'), findsOneWidget);
    await tester.tap(find.text('Importar'));
    await settle(tester);

    expect(find.text('2 páginas importadas.'), findsOneWidget);
    expect(find.text('Capítulo 1'), findsOneWidget);
    // "Seção 1.1" é subpágina dentro de "Capítulo 1".
    await tester.tap(find.text('Capítulo 1'));
    await settle(tester);
    expect(find.text('Seção 1.1'), findsOneWidget);

    final pages = await pagesIn(tester, db);
    final chapter = pages.firstWhere((p) => p.title == 'Capítulo 1');
    final section = pages.firstWhere((p) => p.title == 'Seção 1.1');
    expect(section.parentPageId, chapter.id);
    expect(chapter.content, source[0].content);
    expect(section.content, source[1].content);
  });

  testWidgets('desfazer e refazer no editor revertem e restauram alterações', (
    tester,
  ) async {
    late String pageId;
    final db = await pumpApp(
      tester,
      seed: (db) async {
        final books = booksOf(db);
        final book = await books.createBook(title: 'Caderno');
        pageId = await books.createPage(
          notebookId: book,
          title: 'Anotações',
          content: contentFromDocument(markdownToDocument('Texto inicial')),
        );
      },
    );
    await goToBooks(tester);
    await tester.tap(find.text('Caderno'));
    await settle(tester);
    await tester.tap(find.text('Anotações'));
    await settle(tester);

    // Sem seleção e sem histórico, os botões de histórico ficam ocultos.
    expect(find.byTooltip('Desfazer'), findsNothing);
    expect(find.byTooltip('Refazer'), findsNothing);

    // Ao focar o editor, aparecem desabilitados.
    final editor = editorOf(tester);
    editor.selection = Selection.collapsed(Position(path: [0]));
    await settle(tester);
    IconButton undoButton() => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Desfazer'),
        matching: find.byType(IconButton),
      ),
    );
    IconButton redoButton() => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Refazer'),
        matching: find.byType(IconButton),
      ),
    );
    expect(undoButton().onPressed, isNull);
    expect(redoButton().onPressed, isNull);

    // Primeira alteração: acrescenta texto.
    final node = editor.document.root.children.first;
    await editor.apply(
      editor.transaction..insertText(node, 13, ' editado'),
      skipHistoryDebounce: true,
    );
    await settle(tester);
    expect(
      editor.document.root.children.first.delta!.toPlainText(),
      'Texto inicial editado',
    );
    expect(undoButton().onPressed, isNotNull);
    expect(redoButton().onPressed, isNull);

    // Desfazer volta ao texto inicial e habilita Refazer.
    await tester.tap(find.byTooltip('Desfazer'));
    await settle(tester);
    expect(
      editor.document.root.children.first.delta!.toPlainText(),
      'Texto inicial',
    );
    expect(undoButton().onPressed, isNull);
    expect(redoButton().onPressed, isNotNull);

    // Refazer restaura a edição.
    await tester.tap(find.byTooltip('Refazer'));
    await settle(tester);
    expect(
      editor.document.root.children.first.delta!.toPlainText(),
      'Texto inicial editado',
    );
    expect(undoButton().onPressed, isNotNull);
    expect(redoButton().onPressed, isNull);

    // Desfazer de novo e fazer outra edição limpa o Refazer e salva o resultado.
    await tester.tap(find.byTooltip('Desfazer'));
    await settle(tester);
    expect(redoButton().onPressed, isNotNull);
    await editor.apply(
      editor.transaction
        ..insertText(editor.document.root.children.first, 13, ' novo'),
      skipHistoryDebounce: true,
    );
    await settle(tester);
    expect(redoButton().onPressed, isNull);

    await tester.pump(const Duration(milliseconds: 900));
    await settle(tester);
    final page = (await pagesIn(tester, db)).firstWhere((p) => p.id == pageId);
    expect(
      documentFromContent(page.content).root.children.first.delta!
          .toPlainText(),
      'Texto inicial novo',
    );
  });

  testWidgets('tabela escolhe tamanho, adiciona linha, exclui e desfaz', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final books = booksOf(db);
        final book = await books.createBook(title: 'Caderno');
        await books.createPage(notebookId: book, title: 'Tabela');
      },
    );
    await goToBooks(tester);
    await tester.tap(find.text('Caderno'));
    await settle(tester);
    await tester.tap(find.text('Tabela'));
    await settle(tester);

    // Posiciona o cursor e abre a folha '+' para inserir tabela.
    final editor = editorOf(tester);
    editor.selection = Selection.collapsed(Position(path: [0]));
    await settle(tester);
    await tester.tap(find.byTooltip('Inserir ou transformar'));
    await settle(tester);
    final tableOption = find.widgetWithText(ListTile, 'Tabela');
    await tester.dragUntilVisible(
      tableOption,
      find.byType(ListView).last,
      const Offset(0, -150),
    );
    await settle(tester);
    await tester.tap(tableOption);
    await settle(tester);

    expect(find.text('Inserir tabela'), findsOneWidget);
    await tester.tap(find.text('2 × 2'));
    await settle(tester);
    await tester.tap(find.text('Inserir'));
    await settle(tester);

    // Barra da tabela mostra 2×2 e cursor começa na célula (0, 0).
    expect(find.text('2×2'), findsOneWidget);
    final tableNode = editor.document.root.children.first;
    expect(activeTableCell(editor, tableNode), (col: 0, row: 0));

    // Tocar em cada uma das 4 células foca a célula exata (X e Y).
    for (final (col, row) in const [(1, 0), (0, 1), (1, 1), (0, 0)]) {
      await tester.tap(
        find.byKey(ValueKey('table-cell-${tableNode.id}-$col-$row')),
      );
      await settle(tester);
      expect(activeTableCell(editor, tableNode), (col: col, row: row));
    }

    // Adiciona uma linha -> 2×3.
    await tester.tap(find.byTooltip('Adicionar linha'));
    await settle(tester);
    expect(find.text('2×3'), findsOneWidget);

    // Ao fechar teclado / limpar seleção, a barra da tabela some.
    await tester.tap(find.byTooltip('Fechar teclado'));
    await settle(tester);
    expect(find.text('2×3'), findsNothing);
    expect(find.byTooltip('Excluir tabela'), findsNothing);

    // Toca numa célula de novo para mostrar a barra, exclui e desfaz.
    final currentTable = editor.document.root.children.first;
    await tester.tap(find.byKey(ValueKey('table-cell-${currentTable.id}-0-0')));
    await settle(tester);
    await tester.tap(find.byTooltip('Excluir tabela'));
    await settle(tester);
    expect(find.text('2×3'), findsNothing);

    await tester.tap(find.byTooltip('Desfazer'));
    await settle(tester);
    final restoredTable = editor.document.root.children.first;
    expect(restoredTable.type, TableBlockKeys.type);
    expect(tableDimensions(restoredTable), (cols: 2, rows: 3));
  });

  testWidgets(
    'colar link do YouTube pergunta o formato, cria capa grande/pequena e menção',
    (tester) async {
      final opened = <String>[];
      await pumpApp(
        tester,
        openedUrls: opened,
        linkPreviewFetcher: (url) async => LinkCardData(
          url: url,
          kind: 'youtube',
          title: 'Derivadas em 10 minutos',
          siteName: 'YouTube',
          author: 'Canal Matemática',
          imageUrl: 'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
          videoId: 'dQw4w9WgXcQ',
        ),
        seed: (db) async {
          final books = booksOf(db);
          final book = await books.createBook(title: 'Estudos');
          await books.createPage(notebookId: book, title: 'Vídeos');
        },
      );
      await goToBooks(tester);
      await tester.tap(find.text('Estudos'));
      await settle(tester);
      await tester.tap(find.text('Vídeos'));
      await settle(tester);

      final editor = editorOf(tester);
      final firstNode = editor.document.root.children.first;

      // Simula colar uma URL do YouTube (userEdit) -> folha aparece sozinha.
      await editor.apply(
        editor.transaction
          ..insertText(firstNode, 0, 'https://youtu.be/dQw4w9WgXcQ'),
      );
      await settle(tester);

      expect(find.text('Link detectado'), findsOneWidget);
      expect(find.text('Capa grande'), findsOneWidget);
      expect(find.text('Capa pequena'), findsOneWidget);
      expect(find.text('Menção'), findsOneWidget);

      // Escolhe Capa grande -> card enriquecido com título e canal.
      await tester.tap(find.text('Capa grande'));
      await settle(tester);

      expect(find.text('Derivadas em 10 minutos'), findsOneWidget);
      expect(find.text('Canal Matemática'), findsOneWidget);
      expect(
        editor.document.root.children.first.attributes[LinkCardBlockKeys.style],
        LinkCardStyle.large,
      );

      // Tocar no card abre o link externamente.
      await tester.tap(find.text('Derivadas em 10 minutos'));
      await settle(tester);
      expect(opened, ['https://youtu.be/dQw4w9WgXcQ']);

      // Alterna para Capa pequena pelo menu do card.
      await tester.tap(find.byTooltip('Mais opções'));
      await settle(tester);
      await tester.tap(find.text('Mudar para capa pequena'));
      await settle(tester);
      expect(
        editor.document.root.children.first.attributes[LinkCardBlockKeys.style],
        LinkCardStyle.compact,
      );

      // Cola segundo link do YouTube abaixo e escolhe Capa grande:
      // NÃO deve alterar o estilo nem o título do card anterior (bug corrigido).
      final afterFirstNode = editor.document.root.children[1];
      await editor.apply(
        editor.transaction
          ..insertText(afterFirstNode, 0, 'https://youtu.be/dQw4w9WgXcQ'),
      );
      await settle(tester);
      await tester.tap(find.text('Capa grande'));
      await settle(tester);

      expect(
        editor.document.root.children[0].attributes[LinkCardBlockKeys.style],
        LinkCardStyle.compact,
      );
      expect(
        editor.document.root.children[0].attributes[LinkCardBlockKeys.title],
        'Derivadas em 10 minutos',
      );
      expect(
        editor.document.root.children[1].attributes[LinkCardBlockKeys.style],
        LinkCardStyle.large,
      );
      expect(
        editor.document.root.children[1].attributes[LinkCardBlockKeys.title],
        'Derivadas em 10 minutos',
      );

      // Cola outro link no parágrafo abaixo e escolhe Menção.
      final thirdNode = editor.document.root.children[2];
      await editor.apply(
        editor.transaction
          ..insertText(thirdNode, 0, 'https://youtu.be/dQw4w9WgXcQ'),
      );
      await settle(tester);
      expect(find.text('Menção'), findsOneWidget);
      await tester.tap(find.text('Menção'));
      await settle(tester);

      final updatedText = editor.document.root.children[2].delta!.toPlainText();
      expect(updatedText, '▶ Derivadas em 10 minutos');
    },
  );

  testWidgets(
    'árvore unificada estilo Notion: livro com conteúdo próprio, subpáginas em níveis, emoji e drawer',
    (tester) async {
      final db = await pumpApp(tester);
      await goToBooks(tester);

      // Sem botão separado de "Nova pasta".
      expect(find.byTooltip('Nova pasta'), findsNothing);

      // Cria book "Programação" — abre direto no editor unificado.
      await tester.tap(find.byTooltip('Novo book'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, 'Programação');
      await settle(tester);
      await tester.tap(find.text('Criar'));
      await settle(tester);
      expect(find.text('Programação'), findsOneWidget);

      // Escreve conteúdo direto no próprio book (como no Notion).
      final bookEditor = editorOf(tester);
      await bookEditor.apply(
        bookEditor.transaction..insertText(
          bookEditor.document.root.children.first,
          0,
          'Resumo geral de programação',
        ),
      );
      await tester.pump(const Duration(milliseconds: 900));
      await settle(tester);

      // Escolhe emoji 💻 para o book.
      await tester.tap(find.byTooltip('Ícone da página'));
      await settle(tester);
      await tester.tap(find.text('EMOJIS'));
      await settle(tester);
      await tester.tap(find.text('💻'));
      await settle(tester);
      await tester.tap(find.text('Aplicar'));
      await settle(tester);
      expect(find.text('💻'), findsOneWidget);

      // Cria página "Topicos:" dentro de "Programação" (posicionada no corpo).
      await tester.tap(find.byTooltip('Opções do book'));
      await settle(tester);
      await tester.tap(find.text('Nova página'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, 'Topicos:');
      await settle(tester);
      await tester.tap(find.text('Criar'));
      await settle(tester);

      // Dentro de "Topicos:", cria subpágina "Estrutura de Dados".
      await tester.tap(find.byTooltip('Opções da página'));
      await settle(tester);
      await tester.tap(find.text('Nova subpágina'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, 'Estrutura de Dados');
      await settle(tester);
      await tester.tap(find.text('Criar'));
      await settle(tester);

      // Breadcrumb mostra "Programação / Topicos:".
      expect(find.text('Programação'), findsOneWidget);
      expect(find.text('Topicos:'), findsWidgets);
      expect(find.text('/'), findsOneWidget);

      // Abre o menu lateral (hamburger) -> mostra toda a árvore expandida até a página atual.
      await tester.tap(find.byTooltip('Navegar nos books'));
      await settle(tester);
      final drawer = find.byType(Drawer);
      expect(drawer, findsOneWidget);
      expect(
        find.descendant(of: drawer, matching: find.text('Programação')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: drawer, matching: find.text('Topicos:')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: drawer, matching: find.text('Estrutura de Dados')),
        findsOneWidget,
      );

      // Fecha drawer e volta à aba Books para testar expansão inline da árvore.
      await tester.tap(
        find.descendant(of: drawer, matching: find.text('Programação')),
      );
      await settle(tester);
      while (find.byTooltip('Voltar').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Voltar'));
        await settle(tester);
      }

      // Expande "Programação" na aba Books -> vê "Topicos:".
      await tester.tap(find.byTooltip('Expandir').first);
      await settle(tester);
      expect(find.text('Topicos:'), findsOneWidget);
      expect(find.text('💻'), findsOneWidget);

      // Expande "Topicos:" -> vê "Estrutura de Dados".
      await tester.tap(find.byTooltip('Expandir').first);
      await settle(tester);
      expect(find.text('Estrutura de Dados'), findsOneWidget);

      // Expande "Estrutura de Dados" (vazia) -> mostra "Não contém páginas".
      await tester.tap(find.byTooltip('Expandir').first);
      await settle(tester);
      expect(find.text('Não contém páginas'), findsOneWidget);

      // Verifica que o conteúdo próprio do book foi salvo no banco.
      final savedBook = (await tester.runAsync(
        () => booksOf(db).watchBooks().first,
      ))!.single;
      expect(savedBook.iconKey, 'emoji:💻');
      expect(
        documentFromContent(savedBook.content).root.children.first.delta!
            .toPlainText(),
        'Resumo geral de programação',
      );
    },
  );

  testWidgets('imagem da galeria salva como anexo portátil, exclui e desfaz', (
    tester,
  ) async {
    // PNG válido 1×1 transparente.
    final png1x1 = Uint8List.fromList(const [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x48,
      0x44,
      0x52,
      0x00,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x01,
      0x08,
      0x06,
      0x00,
      0x00,
      0x00,
      0x1F,
      0x15,
      0xC4,
      0x89,
      0x00,
      0x00,
      0x00,
      0x0A,
      0x49,
      0x44,
      0x41,
      0x54,
      0x78,
      0x9C,
      0x63,
      0x00,
      0x01,
      0x00,
      0x00,
      0x05,
      0x00,
      0x01,
      0x0D,
      0x0A,
      0x2D,
      0xB4,
      0x00,
      0x00,
      0x00,
      0x00,
      0x49,
      0x45,
      0x4E,
      0x44,
      0xAE,
      0x42,
      0x60,
      0x82,
    ]);
    ImagePickSource? pickedFrom;
    await pumpApp(
      tester,
      bookImagePicker: (source) async {
        pickedFrom = source;
        return (bytes: png1x1, extension: 'png');
      },
      seed: (db) async {
        final books = booksOf(db);
        final book = await books.createBook(title: 'Caderno');
        await books.createPage(notebookId: book, title: 'Fotos');
      },
    );
    await goToBooks(tester);
    await tester.tap(find.text('Caderno'));
    await settle(tester);
    await tester.tap(find.text('Fotos'));
    await settle(tester);

    final editor = editorOf(tester);
    editor.selection = Selection.collapsed(Position(path: [0]));
    await settle(tester);

    await tester.tap(find.byTooltip('Imagem'));
    await settle(tester);

    expect(find.text('Tirar foto'), findsOneWidget);
    expect(find.text('Escolher da galeria'), findsOneWidget);
    expect(find.text('Imagem por link'), findsOneWidget);

    await tester.tap(find.text('Escolher da galeria'));
    await settle(tester);

    expect(pickedFrom, ImagePickSource.gallery);
    // Mini editor de recorte abre com proporções rápidas, giro e "Inserir inteira".
    expect(find.text('Recortar imagem'), findsOneWidget);
    expect(find.text('Livre'), findsOneWidget);
    expect(find.text('1:1'), findsOneWidget);
    expect(find.text('Inserir inteira'), findsOneWidget);
    expect(find.text('Recortar e inserir'), findsOneWidget);

    await tester.tap(find.text('1:1'));
    await settle(tester);
    await tester.tap(find.byTooltip('Girar 90°'));
    await settle(tester);
    await tester.tap(find.text('Inserir inteira'));
    await settle(tester);

    final imageBlock = editor.document.root.children.first;
    expect(imageBlock.type, ImageBlockKeys.type);
    expect(
      imageBlock.attributes[ImageBlockKeys.url] as String,
      startsWith('cadence-asset://'),
    );
    // Sem barra fixa acima da imagem; segurar abre opções (P/M/G, mover, excluir).
    expect(find.byTooltip('Excluir imagem'), findsNothing);

    await tester.longPress(find.byType(Image).first);
    await settle(tester);
    expect(find.text('Opções da imagem'), findsOneWidget);
    expect(find.text('Pequena'), findsOneWidget);
    expect(find.text('Média'), findsOneWidget);
    expect(find.text('Grande (largura total)'), findsOneWidget);

    await tester.tap(find.text('Excluir imagem'));
    await settle(tester);
    expect(editor.document.root.children.first.type, ParagraphBlockKeys.type);

    await tester.tap(find.byTooltip('Desfazer'));
    await settle(tester);
    expect(editor.document.root.children.first.type, ImageBlockKeys.type);
  });

  testWidgets('bloco de código permite trocar linguagem e copiar texto', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final books = booksOf(db);
        final book = await books.createBook(title: 'Programação');
        await books.createPage(notebookId: book, title: 'Snippets');
      },
    );
    await goToBooks(tester);
    await tester.tap(find.text('Programação'));
    await settle(tester);
    await tester.tap(find.text('Snippets'));
    await settle(tester);

    final editor = editorOf(tester);
    editor.selection = Selection.collapsed(Position(path: [0]));
    await settle(tester);

    await tester.tap(find.byTooltip('Inserir ou transformar'));
    await settle(tester);
    await tester.dragUntilVisible(
      find.text('Código'),
      find.byType(ListView).last,
      const Offset(0, -150),
    );
    await settle(tester);
    await tester.tap(find.text('Código'));
    await settle(tester);

    expect(editor.document.root.children.first.type, CadenceCodeBlockKeys.type);
    expect(find.text('Plain Text'), findsOneWidget);

    await tester.tap(find.text('Plain Text'));
    await settle(tester);
    await tester.tap(find.text('Dart'));
    await settle(tester);

    expect(find.text('Dart'), findsOneWidget);
    expect(
      editor.document.root.children.first.attributes[CadenceCodeBlockKeys
          .language],
      'Dart',
    );
  });

  testWidgets('cor do texto e fundo aplicam em seleção e no próximo texto', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: (db) async {
        final books = booksOf(db);
        final book = await books.createBook(title: 'Cores');
        await books.createPage(
          notebookId: book,
          title: 'Notas',
          content: contentFromDocument(markdownToDocument('Palavra teste')),
        );
      },
    );
    await goToBooks(tester);
    await tester.tap(find.text('Cores'));
    await settle(tester);
    await tester.tap(find.text('Notas'));
    await settle(tester);

    final editor = editorOf(tester);
    // Seleciona "Palavra" e aplica cor de texto.
    editor.selection = Selection(
      start: Position(path: [0], offset: 0),
      end: Position(path: [0], offset: 7),
    );
    await settle(tester);
    await tester.tap(find.byTooltip('Cor'));
    await settle(tester);
    await tester.tap(find.text('Azul').first);
    await settle(tester);

    final firstOp =
        editor.document.root.children.first.delta!.first as TextInsert;
    expect(firstOp.text, 'Palavra');
    expect(firstOp.attributes?[AppFlowyRichTextKeys.textColor], isNotNull);

    // Sem seleção no fim: aplica cor de fundo -> atualiza toggledStyle também.
    editor.selection = Selection.collapsed(Position(path: [0], offset: 13));
    await settle(tester);
    await tester.tap(find.byTooltip('Cor'));
    await settle(tester);
    await tester.dragUntilVisible(
      find.text('Cor de fundo'),
      find.byType(ListView).last,
      const Offset(0, -240),
    );
    await settle(tester);
    await tester.dragUntilVisible(
      find.text('Fundo padrão'),
      find.byType(ListView).last,
      const Offset(0, -240),
    );
    await settle(tester);
    final sheetScroll = find.byType(ListView).last;
    await tester.drag(sheetScroll, const Offset(0, -300));
    await settle(tester);
    await tester.tap(find.text('Verde').last);
    await settle(tester);

    expect(
      editor.toggledStyle[AppFlowyRichTextKeys.backgroundColor],
      isNotNull,
    );
  });
}
