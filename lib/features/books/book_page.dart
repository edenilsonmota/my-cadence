import 'package:flutter/material.dart';

import 'page_editor_page.dart';

/// Rota `/book/:id`: abre o caderno diretamente no editor unificado estilo
/// Notion (ícone/emoji, título, subpáginas clicáveis e conteúdo próprio).
class BookPage extends StatelessWidget {
  const BookPage({required this.notebookId, super.key});

  final String notebookId;

  @override
  Widget build(BuildContext context) =>
      PageEditorPage.book(notebookId: notebookId);
}
