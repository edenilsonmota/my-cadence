import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/l10n.dart';
import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../data/providers.dart';
import '../../features/tasks/task_draft.dart';
import '../../features/tasks/task_providers.dart';
import '../../shared/widgets/tab_scaffold.dart';
import 'share_payload.dart';

/// Tela aberta quando outro app compartilha texto ou link com o Cadence:
/// transforma o conteúdo em tarefa.
class ShareReceivePage extends ConsumerStatefulWidget {
  const ShareReceivePage({required this.payload, super.key});

  final SharedTextPayload payload;

  @override
  ConsumerState<ShareReceivePage> createState() => _ShareReceivePageState();
}

class _ShareReceivePageState extends ConsumerState<ShareReceivePage> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final parsed = parseSharedText(widget.payload);
    _title = TextEditingController(text: parsed.title);
    _body = TextEditingController(text: parsed.body);
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _saveTask() async {
    final title = _title.text.trim();
    if (title.isEmpty || _saving) return;
    final l10n = context.l10n;
    final today = ref.read(todayProvider);
    final tasks = ref.read(tasksRepositoryProvider);
    setState(() => _saving = true);
    final id = await tasks.createTask(
      title: title,
      notes: _body.text.trim().isEmpty ? null : _body.text.trim(),
      dueAt: today,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.shareSavedTask)));
    context.pushReplacement(Routes.task(id));
  }

  void _openTaskForm() {
    final today = ref.read(todayProvider);
    final draft = TaskDraft(
      title: _title.text.trim(),
      notes: _body.text.trim(),
      dueDate: today,
    );
    context.pushReplacement(Routes.newTask(), extra: draft);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final space = context.space;

    return Scaffold(
      appBar: TabAppBar(title: l10n.shareReceiveTitle),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          space.page,
          space.sm,
          space.page,
          space.xl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          TextField(
            controller: _title,
            decoration: InputDecoration(labelText: l10n.fieldTitle),
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: space.md),
          TextField(
            controller: _body,
            decoration: InputDecoration(labelText: l10n.fieldNotes),
            minLines: 3,
            maxLines: 6,
          ),
          SizedBox(height: space.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : _openTaskForm,
                  child: Text(l10n.actionMoreOptions),
                ),
              ),
              SizedBox(width: space.sm),
              Expanded(
                child: FilledButton(
                  onPressed: _saving || _title.text.trim().isEmpty
                      ? null
                      : _saveTask,
                  child: Text(l10n.actionSave),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
