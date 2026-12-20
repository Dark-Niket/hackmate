import 'package:flutter_test/flutter_test.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:hackmate/domain/services/state_machine.dart';

Milestone _makeMilestone(MilestoneStatus status) {
  return Milestone(
    id: 'ms-1',
    hackathonId: 'hack-1',
    title: 'PPT Submission',
    category: MilestoneCategory.pptSubmission,
    dueAt: DateTime.utc(2027, 1, 12, 14, 30),
    timezone: 'Asia/Kolkata',
    status: status,
  );
}

HackTask _makeTask({
  required TaskStatus status,
  List<ChecklistItem> checklist = const <ChecklistItem>[],
}) {
  final now = DateTime.utc(2026, 12, 20);
  return HackTask(
    id: 'task-1',
    hackathonId: 'hack-1',
    title: 'Implement auth API',
    status: status,
    priority: TaskPriority.high,
    creatorId: 'user-1',
    reviewerId: 'user-2',
    assigneeIds: const <String>['user-1'],
    timezone: 'UTC',
    checklist: checklist,
    dependsOnTaskIds: const <String>[],
    reviews: const <TaskReview>[],
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('MilestoneStateMachine', () {
    test('keeps readyToSubmit, submitted, and confirmed distinct', () {
      final prepared = _makeMilestone(MilestoneStatus.readyToSubmit);
      final submitted = _makeMilestone(MilestoneStatus.submitted);
      final confirmed = _makeMilestone(MilestoneStatus.confirmed);

      expect(MilestoneStateMachine.canRecordSubmission(prepared), isTrue);
      expect(MilestoneStateMachine.canConfirm(prepared), isFalse);

      expect(MilestoneStateMachine.canRecordSubmission(submitted), isFalse);
      expect(MilestoneStateMachine.canConfirm(submitted), isTrue);

      expect(MilestoneStateMachine.canRecordSubmission(confirmed), isFalse);
      expect(MilestoneStateMachine.canConfirm(confirmed), isFalse);
    });
  });

  group('TaskStateMachine', () {
    test('requires completed checklist before submitting for review', () {
      final incompleteTask = _makeTask(
        status: TaskStatus.inProgress,
        checklist: const <ChecklistItem>[
          ChecklistItem(id: 'c1', title: 'Write tests', isCompleted: true),
          ChecklistItem(id: 'c2', title: 'Update docs', isCompleted: false),
        ],
      );
      expect(TaskStateMachine.canSubmitForReview(incompleteTask), isFalse);

      final completeTask = _makeTask(
        status: TaskStatus.inProgress,
        checklist: const <ChecklistItem>[
          ChecklistItem(id: 'c1', title: 'Write tests', isCompleted: true),
          ChecklistItem(id: 'c2', title: 'Update docs', isCompleted: true),
        ],
      );
      expect(TaskStateMachine.canSubmitForReview(completeTask), isTrue);
    });

    test('blocks submission when task is blocked, approved, or done', () {
      expect(
        TaskStateMachine.canSubmitForReview(
          _makeTask(status: TaskStatus.blocked),
        ),
        isFalse,
      );
      expect(
        TaskStateMachine.canSubmitForReview(
          _makeTask(status: TaskStatus.approved),
        ),
        isFalse,
      );
      expect(
        TaskStateMachine.canSubmitForReview(
          _makeTask(status: TaskStatus.done),
        ),
        isFalse,
      );
    });

    test('maps human review decisions to expected TaskStatus', () {
      final task = _makeTask(status: TaskStatus.readyForReview);

      expect(
        TaskStateMachine.applyReview(task, ReviewDecision.approved),
        TaskStatus.approved,
      );
      expect(
        TaskStateMachine.applyReview(task, ReviewDecision.changesRequested),
        TaskStatus.changesRequested,
      );
      expect(
        TaskStateMachine.applyReview(task, ReviewDecision.blocked),
        TaskStatus.blocked,
      );
    });
  });
}
