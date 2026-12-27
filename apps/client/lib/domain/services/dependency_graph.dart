import '../models/task.dart';

/// Pure domain helpers for task dependency DAG validation and unlock checks.
class DependencyGraph {
  const DependencyGraph._();

  /// Returns true if making [taskId] depend on [dependsOnTaskId] would
  /// introduce a cycle in the task dependency graph.
  static bool wouldCreateCycle({
    required List<HackTask> tasks,
    required String taskId,
    required String dependsOnTaskId,
  }) {
    if (taskId == dependsOnTaskId) {
      return true;
    }

    final byId = <String, HackTask>{
      for (final task in tasks) task.id: task,
    };

    final visited = <String>{};
    final stack = <String>[dependsOnTaskId];

    while (stack.isNotEmpty) {
      final currentId = stack.removeLast();
      if (currentId == taskId) {
        return true;
      }
      if (!visited.add(currentId)) {
        continue;
      }
      final currentTask = byId[currentId];
      if (currentTask == null) {
        continue;
      }
      for (final prereqId in currentTask.dependsOnTaskIds) {
        if (!visited.contains(prereqId)) {
          stack.add(prereqId);
        }
      }
    }

    return false;
  }

  /// Returns the list of prerequisite tasks that have not yet reached
  /// [TaskStatus.approved] or [TaskStatus.done].
  static List<HackTask> blockingPrerequisites({
    required HackTask task,
    required Map<String, HackTask> byId,
  }) {
    final blocking = <HackTask>[];
    for (final depId in task.dependsOnTaskIds) {
      final prereq = byId[depId];
      if (prereq == null) {
        continue;
      }
      if (prereq.status != TaskStatus.approved &&
          prereq.status != TaskStatus.done) {
        blocking.add(prereq);
      }
    }
    return blocking;
  }

  /// Returns true when all prerequisites of [task] are satisfied.
  static bool isUnlocked({
    required HackTask task,
    required Map<String, HackTask> byId,
  }) {
    return blockingPrerequisites(task: task, byId: byId).isEmpty;
  }
}
