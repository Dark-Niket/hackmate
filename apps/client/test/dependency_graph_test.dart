import 'package:flutter_test/flutter_test.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:hackmate/domain/services/dependency_graph.dart';

HackTask _makeTask({
  required String id,
  TaskStatus status = TaskStatus.inProgress,
  List<String> dependsOnTaskIds = const <String>[],
}) {
  final now = DateTime.utc(2026, 12, 20);
  return HackTask(
    id: id,
    hackathonId: 'hack-1',
    title: 'Task $id',
    status: status,
    priority: TaskPriority.normal,
    creatorId: 'user-1',
    assigneeIds: const <String>['user-1'],
    timezone: 'UTC',
    checklist: const <ChecklistItem>[],
    dependsOnTaskIds: dependsOnTaskIds,
    reviews: const <TaskReview>[],
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('DependencyGraph.wouldCreateCycle', () {
    test('detects self-loop', () {
      final tasks = <HackTask>[_makeTask(id: 'a')];

      expect(
        DependencyGraph.wouldCreateCycle(
          tasks: tasks,
          taskId: 'a',
          dependsOnTaskId: 'a',
        ),
        isTrue,
      );
    });

    test('detects direct cycle', () {
      final tasks = <HackTask>[
        _makeTask(id: 'a'),
        _makeTask(id: 'b', dependsOnTaskIds: const <String>['a']),
      ];

      expect(
        DependencyGraph.wouldCreateCycle(
          tasks: tasks,
          taskId: 'a',
          dependsOnTaskId: 'b',
        ),
        isTrue,
      );
    });

    test('detects transitive cycle', () {
      final tasks = <HackTask>[
        _makeTask(id: 'a'),
        _makeTask(id: 'b', dependsOnTaskIds: const <String>['a']),
        _makeTask(id: 'c', dependsOnTaskIds: const <String>['b']),
      ];

      expect(
        DependencyGraph.wouldCreateCycle(
          tasks: tasks,
          taskId: 'a',
          dependsOnTaskId: 'c',
        ),
        isTrue,
      );
    });

    test('allows valid acyclic dependency', () {
      final tasks = <HackTask>[
        _makeTask(id: 'a'),
        _makeTask(id: 'b', dependsOnTaskIds: const <String>['a']),
        _makeTask(id: 'c', dependsOnTaskIds: const <String>['a']),
      ];

      expect(
        DependencyGraph.wouldCreateCycle(
          tasks: tasks,
          taskId: 'c',
          dependsOnTaskId: 'b',
        ),
        isFalse,
      );
    });
  });

  group('DependencyGraph unlock eligibility', () {
    test('only approved and done unlock downstream tasks', () {
      for (final status in TaskStatus.values) {
        final prereq = _makeTask(id: 'prereq', status: status);
        final downstream = _makeTask(
          id: 'downstream',
          dependsOnTaskIds: const <String>['prereq'],
        );
        final byId = <String, HackTask>{
          prereq.id: prereq,
          downstream.id: downstream,
        };

        final shouldUnlock =
            status == TaskStatus.approved || status == TaskStatus.done;

        expect(
          DependencyGraph.isUnlocked(task: downstream, byId: byId),
          shouldUnlock,
          reason: 'Status $status unlock expectation failed',
        );
        expect(
          DependencyGraph.blockingPrerequisites(task: downstream, byId: byId),
          shouldUnlock ? isEmpty : <HackTask>[prereq],
        );
      }
    });

    test('remains blocked if any of multiple prerequisites is incomplete', () {
      final approvedPrereq =
          _makeTask(id: 'p1', status: TaskStatus.approved);
      final pendingPrereq =
          _makeTask(id: 'p2', status: TaskStatus.readyForReview);
      final downstream = _makeTask(
        id: 't1',
        dependsOnTaskIds: const <String>['p1', 'p2'],
      );
      final byId = <String, HackTask>{
        approvedPrereq.id: approvedPrereq,
        pendingPrereq.id: pendingPrereq,
        downstream.id: downstream,
      };

      expect(DependencyGraph.isUnlocked(task: downstream, byId: byId), isFalse);
      expect(
        DependencyGraph.blockingPrerequisites(task: downstream, byId: byId),
        <HackTask>[pendingPrereq],
      );
    });
  });
}
