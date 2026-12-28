import 'package:drift/drift.dart';

import '../../core/dates.dart';
import '../../core/ids.dart';
import '../../core/recurrence.dart';
import '../../core/routine.dart';
import '../db/daos/tags_dao.dart';
import '../db/daos/tasks_dao.dart';
import '../db/database.dart';
import '../db/enums.dart';

/// Tarefas, subtarefas, histórico de rotinas e tags.
class TasksRepository {
  TasksRepository(this._tasks, this._tags);

  final TasksDao _tasks;
  final TagsDao _tags;

  // Leitura

  Future<Task?> getTask(String id) => _tasks.getTask(id);
  Stream<Task?> watchTask(String id) => _tasks.watchTask(id);
  Stream<List<Task>> watchRootTasks() => _tasks.watchRootTasks();
  Stream<List<Task>> watchAllTasks() => _tasks.watchAllTasks();
  Stream<List<Task>> watchOverdue(DateTime before) =>
      _tasks.watchOverdue(before);
  Stream<List<Task>> watchSubtasks(String parentId) =>
      _tasks.watchSubtasks(parentId);
  Stream<List<Task>> watchTasksDueBetween(DateTime from, DateTime to) =>
      _tasks.watchTasksDueBetween(from, to);

  /// Ids da tarefa e de todas as subtarefas (para somar os pomodoros).
  Stream<List<Task>> watchTasksInRange(DateTime from, DateTime to) =>
      _tasks.watchTasksInRange(from, to);
  Stream<List<TaskCompletion>> watchCompletionsBetween(
    DateTime from,
    DateTime to,
  ) => _tasks.watchCompletionsBetween(from, to);
  Future<List<String>> taskTreeIds(String id) => _tasks.taskTreeIds(id);

  // Escrita

  /// Cria a tarefa e devolve o id.
  Future<String> createTask({
    required String title,
    String? parentId,
    TaskKind kind = TaskKind.simples,
    String? notes,
    int priority = 0,
    DateTime? startAt,
    DateTime? dueAt,
    bool hasTime = false,
    String? recurrenceRule,
    bool skipMissed = true,
    int? reminderMinutesBefore,
    String? reminderOffsets,
    ReminderMode reminderMode = ReminderMode.notificacao,
    int? nagIntervalMinutes,
    int? estimatedPomodoros,
    int? estimatedMinutes,
    int? sortOrder,
    String? colorKey,
    String? iconKey,
  }) async {
    final id = newId();
    // Sem ordem explícita, entra no fim da lista das irmãs.
    final order = sortOrder ?? await _tasks.maxSortOrder(parentId) + 1;
    await _tasks.insertTask(
      TasksCompanion.insert(
        id: Value(id),
        title: title,
        parentId: Value(parentId),
        kind: Value(kind),
        notes: Value(notes),
        priority: Value(priority),
        startAt: Value(startAt),
        dueAt: Value(dueAt),
        hasTime: Value(hasTime),
        recurrenceRule: Value(recurrenceRule),
        skipMissed: Value(skipMissed),
        reminderMinutesBefore: Value(reminderMinutesBefore),
        reminderOffsets: Value(reminderOffsets),
        reminderMode: Value(reminderMode),
        nagIntervalMinutes: Value(nagIntervalMinutes),
        estimatedPomodoros: Value(estimatedPomodoros),
        estimatedMinutes: Value(estimatedMinutes),
        sortOrder: Value(order),
        colorKey: Value(colorKey),
        iconKey: Value(iconKey),
      ),
    );
    return id;
  }

  /// Reagenda: grava só início e prazo (com hora). Com [moveSeries] (arrastar
  /// na agenda), a rotina mensal passa a valer no novo dia do mês; sem ela
  /// (adiar), a próxima volta ao dia de sempre.
  Future<void> rescheduleTask(
    String id, {
    required DateTime? startAt,
    required DateTime? dueAt,
    bool hasTime = true,
    TaskStatus? status,
    bool moveSeries = false,
  }) async {
    var rule = const Value<String?>.absent();
    if (moveSeries && dueAt != null) {
      final task = await _tasks.getTask(id);
      final current = task?.recurrenceRule == null
          ? null
          : RecurrenceRule.tryParse(task!.recurrenceRule!);
      if (current?.monthDay != null && task!.dueAt?.day != dueAt.day) {
        rule = Value(current!.copyWith(monthDay: dueAt.day).toRule());
      }
    }
    await _tasks.updateTask(
      id,
      TasksCompanion(
        recurrenceRule: rule,
        startAt: Value(startAt),
        dueAt: Value(dueAt),
        hasTime: Value(hasTime),
        status: status == null ? const Value.absent() : Value(status),
      ),
    );
  }

  /// Grava os campos editáveis de [task] (as colunas de sync não são tocadas).
  Future<void> saveTask(Task task) => _tasks.updateTask(
    task.id,
    TasksCompanion(
      parentId: Value(task.parentId),
      title: Value(task.title),
      notes: Value(task.notes),
      kind: Value(task.kind),
      status: Value(task.status),
      priority: Value(task.priority),
      startAt: Value(task.startAt),
      dueAt: Value(task.dueAt),
      hasTime: Value(task.hasTime),
      recurrenceRule: Value(task.recurrenceRule),
      skipMissed: Value(task.skipMissed),
      reminderMinutesBefore: Value(task.reminderMinutesBefore),
      reminderOffsets: Value(task.reminderOffsets),
      reminderMode: Value(task.reminderMode),
      nagIntervalMinutes: Value(task.nagIntervalMinutes),
      estimatedPomodoros: Value(task.estimatedPomodoros),
      estimatedMinutes: Value(task.estimatedMinutes),
      sortOrder: Value(task.sortOrder),
      completedAt: Value(task.completedAt),
      colorKey: Value(task.colorKey),
      iconKey: Value(task.iconKey),
    ),
  );

  /// Muda o status. `feita` grava [now] em `completedAt`; os outros limpam.
  ///
  /// Rotinas ainda são concluídas como tarefas comuns; avançar para a próxima
  /// ocorrência entra na Etapa 3.
  Future<void> setStatus(String id, TaskStatus status, {DateTime? now}) =>
      _tasks.updateTask(
        id,
        TasksCompanion(
          status: Value(status),
          completedAt: Value(
            status == TaskStatus.feita ? now ?? DateTime.now() : null,
          ),
        ),
      );

  /// Conclui a tarefa e devolve como ela ficou.
  ///
  /// Rotina (com recorrência e prazo): grava a ocorrência no histórico, avança
  /// prazo e início para a próxima ocorrência futura e reabre as subtarefas
  /// (checklist da rotina). Se a série acabou (UNTIL), marca como feita.
  Future<Task?> completeTask(String id, {DateTime? now}) =>
      _tasks.transaction(() async {
        final at = now ?? DateTime.now();
        final task = await _tasks.getTask(id);
        if (task == null) return null;
        final rule = task.recurrenceRule;
        final due = task.dueAt;
        if (rule == null || due == null) {
          await setStatus(id, TaskStatus.feita, now: at);
          return _tasks.getTask(id);
        }

        final advance = advanceRoutine(
          rule: RecurrenceRule.parse(rule),
          dueAt: due,
          startAt: task.startAt,
          hasTime: task.hasTime,
          now: at,
        );
        await addCompletion(id, advance.occurrence);
        if (advance.finished) {
          await setStatus(id, TaskStatus.feita, now: at);
        } else {
          await _tasks.updateTask(
            id,
            TasksCompanion(
              dueAt: Value(advance.nextDue),
              startAt: Value(advance.nextStart),
              status: const Value(TaskStatus.aFazer),
              completedAt: const Value(null),
            ),
          );
          for (final subId in (await _tasks.taskTreeIds(id)).skip(1)) {
            await setStatus(subId, TaskStatus.aFazer);
          }
        }
        return _tasks.getTask(id);
      });

  /// Grava a nova ordem das irmãs (posição na lista = `sortOrder`).
  Future<void> reorder(List<String> orderedIds) => _tasks.reorder(orderedIds);

  /// Exclui a tarefa e todas as subtarefas. Devolve os ids excluídos, para
  /// desfazer com [restoreTasks].
  Future<List<String>> deleteTask(String id) => _tasks.softDeleteTaskTree(id);

  Future<void> restoreTasks(List<String> ids) => _tasks.restoreTasks(ids);

  Stream<List<Task>> watchDeletedTasks() => _tasks.watchDeletedTasks();

  Future<void> restoreTaskFromTrash(String id) =>
      _tasks.restoreTaskFromTrash(id);

  // Histórico de rotinas

  Stream<List<TaskCompletion>> watchCompletions(String taskId) =>
      _tasks.watchCompletions(taskId);

  Future<String> addCompletion(
    String taskId,
    DateTime occurrence, {
    OccurrenceStatus status = OccurrenceStatus.concluida,
  }) async {
    final id = _completionId(taskId, occurrence);
    if (await _tasks.getCompletionEvenDeleted(id) != null) {
      // Falta que virou conclusão, ou conclusão desfeita e refeita.
      await _tasks.updateCompletion(
        id,
        TaskCompletionsCompanion(
          status: Value(status),
          deletedAt: const Value(null),
        ),
      );
      return id;
    }
    await _tasks.insertCompletion(
      TaskCompletionsCompanion.insert(
        id: Value(id),
        taskId: taskId,
        occurrence: occurrence,
        status: Value(status),
      ),
    );
    return id;
  }

  /// A mesma ocorrência tem o mesmo id em todos os aparelhos: a falta que um
  /// deduziu e a conclusão feita no outro são uma linha só, e a pessoa vence.
  static String _completionId(String taskId, DateTime occurrence) => stableId(
    'completion:$taskId:${occurrence.millisecondsSinceEpoch ~/ 1000}',
  );

  /// Registra a falta, se a ocorrência ainda não tiver história nenhuma.
  Future<bool> _addMissed(String taskId, DateTime occurrence) async {
    final id = _completionId(taskId, occurrence);
    if (await _tasks.getCompletionEvenDeleted(id) != null) return false;
    await _tasks.insertMissedCompletion(
      TaskCompletionsCompanion.insert(
        id: Value(id),
        taskId: taskId,
        occurrence: occurrence,
        status: const Value(OccurrenceStatus.naoConcluida),
      ),
      at: occurrence,
    );
    return true;
  }

  /// Altera o status de uma ocorrência já registrada no histórico (ex.: marcar
  /// como concluída uma ocorrência que tinha ficado como não concluída).
  Future<void> setCompletionStatus(String id, OccurrenceStatus status) => _tasks
      .updateCompletion(id, TaskCompletionsCompanion(status: Value(status)));

  Future<void> deleteCompletion(String id) => _tasks.softDeleteCompletion(id);

  /// Dá baixa como `naoConcluida` em ocorrências passadas de rotinas não
  /// acumulativas (`skipMissed == true`) e avança o prazo para [today] ou a
  /// próxima ocorrência da regra. Devolve quantas faltas foram registradas.
  Future<int> rolloverMissedRoutines(DateTime today) =>
      _tasks.transaction(() async {
        final todayStart = startOfDay(today);
        final candidates = await _tasks.getRoutinesToRollover(todayStart);
        var recordedCount = 0;
        for (final task in candidates) {
          final rule = RecurrenceRule.tryParse(task.recurrenceRule!);
          final dueAt = task.dueAt;
          if (rule == null || dueAt == null) continue;
          final rollover = rolloverMissedRoutine(
            rule: rule,
            dueAt: dueAt,
            today: todayStart,
            startAt: task.startAt,
          );
          if (rollover == null) continue;

          final existing = await _tasks.watchCompletions(task.id).first;
          final existingDays = {
            for (final c in existing) startOfDay(c.occurrence),
          };
          for (final missed in rollover.missedOccurrences) {
            if (existingDays.add(startOfDay(missed)) &&
                await _addMissed(task.id, missed)) {
              recordedCount++;
            }
          }

          if (rollover.finished) {
            await _tasks.updateTaskAutomatically(
              task.id,
              const TasksCompanion(
                status: Value(TaskStatus.feita),
                completedAt: Value(null),
              ),
            );
          } else {
            await _tasks.updateTaskAutomatically(
              task.id,
              TasksCompanion(
                dueAt: Value(rollover.nextDue),
                startAt: Value(rollover.nextStart),
                status: const Value(TaskStatus.aFazer),
                completedAt: const Value(null),
              ),
            );
            for (final subId in (await _tasks.taskTreeIds(task.id)).skip(1)) {
              final sub = await _tasks.getTask(subId);
              if (sub == null || sub.status == TaskStatus.aFazer) continue;
              await _tasks.updateTaskAutomatically(
                subId,
                const TasksCompanion(
                  status: Value(TaskStatus.aFazer),
                  completedAt: Value(null),
                ),
              );
            }
          }
        }
        return recordedCount;
      });

  // Tags

  Stream<List<Tag>> watchTags() => _tags.watchTags();
  Stream<List<Tag>> watchTagsOfTask(String taskId) =>
      _tags.watchTagsOfTask(taskId);

  /// Mapa tarefa → ids das tags dela.
  Stream<Map<String, Set<String>>> watchTagIdsByTask() =>
      _tags.watchAllLinks().map((links) {
        final map = <String, Set<String>>{};
        for (final link in links) {
          (map[link.taskId] ??= {}).add(link.tagId);
        }
        return map;
      });

  /// Deixa a tarefa exatamente com as tags [tagIds].
  Future<void> setTaskTags(String taskId, Set<String> tagIds) =>
      _tags.transaction(() async {
        final current = {
          for (final tag in await _tags.watchTagsOfTask(taskId).first) tag.id,
        };
        for (final id in tagIds.difference(current)) {
          await _tags.addTagToTask(taskId, id);
        }
        for (final id in current.difference(tagIds)) {
          await _tags.removeTagFromTask(taskId, id);
        }
      });

  Future<String> createTag({
    required String name,
    required String colorKey,
  }) async {
    final id = newId();
    await _tags.insertTag(
      TagsCompanion.insert(
        id: Value(id),
        name: name,
        colorKey: Value(colorKey),
      ),
    );
    return id;
  }

  Future<void> saveTag(Tag tag) => _tags.updateTag(
    tag.id,
    TagsCompanion(name: Value(tag.name), colorKey: Value(tag.colorKey)),
  );

  Future<void> deleteTag(String id) => _tags.softDeleteTag(id);

  Stream<List<Tag>> watchDeletedTags() => _tags.watchDeletedTags();

  Future<void> restoreTag(String id) => _tags.restoreTag(id);

  Future<void> addTagToTask(String taskId, String tagId) =>
      _tags.addTagToTask(taskId, tagId);

  Future<void> removeTagFromTask(String taskId, String tagId) =>
      _tags.removeTagFromTask(taskId, tagId);
}
