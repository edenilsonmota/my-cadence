import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/database.dart';
import '../../../data/providers.dart';
import '../task_providers.dart';
import 'hub_stats.dart';

/// Ids da tarefa e de todas as subtarefas (só a própria, até a lista carregar).
final taskTreeIdsProvider = Provider.autoDispose.family<List<String>, String>((
  ref,
  id,
) {
  final tasks = ref.watch(allTasksProvider).value;
  return tasks == null ? [id] : subtreeIds(tasks, id);
});

/// Mesmo que [taskTreeIdsProvider], mas só muda quando os ids mudam (a
/// lista de tarefas emite a cada edição).
List<String> _treeIds(Ref ref, String id) => ref
    .watch(taskTreeIdsProvider(id).select((ids) => ids.join(',')))
    .split(',');

/// Sessões de pomodoro da tarefa e das subtarefas.
final taskSessionsProvider = StreamProvider.autoDispose
    .family<List<PomodoroSession>, String>(
      (ref, id) => ref
          .watch(pomodoroRepositoryProvider)
          .watchSessionsOfTasks(_treeIds(ref, id)),
    );
