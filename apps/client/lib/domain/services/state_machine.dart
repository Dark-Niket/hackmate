import '../models/milestone.dart';
import '../models/task.dart';

/// Transition rules for [HackTask] review and submission workflows.
class TaskStateMachine {
  const TaskStateMachine._();

  /// Returns true if [task] can be submitted for human review.
  ///
  /// Blocked, already-approved, and completed tasks cannot be submitted, and
  /// any non-empty acceptance checklist must be fully completed.
  static bool canSubmitForReview(HackTask task) {
    if (task.status == TaskStatus.blocked ||
        task.status == TaskStatus.approved ||
        task.status == TaskStatus.done) {
      return false;
    }
    return task.checklist.every((item) => item.isCompleted);
  }

  /// Maps a human [ReviewDecision] to the resulting [TaskStatus].
  static TaskStatus applyReview(HackTask task, ReviewDecision decision) {
    switch (decision) {
      case ReviewDecision.approved:
        return TaskStatus.approved;
      case ReviewDecision.changesRequested:
        return TaskStatus.changesRequested;
      case ReviewDecision.blocked:
        return TaskStatus.blocked;
    }
  }
}

/// Transition rules for [Milestone] submission lifecycle.
///
/// Preserves the distinction between prepared ([MilestoneStatus.readyToSubmit]),
/// [MilestoneStatus.submitted], and [MilestoneStatus.confirmed].
class MilestoneStateMachine {
  const MilestoneStateMachine._();

  /// Returns true when a milestone is prepared and ready to record submission.
  static bool canRecordSubmission(Milestone milestone) {
    return milestone.status == MilestoneStatus.readyToSubmit;
  }

  /// Returns true when a milestone has been submitted and can be confirmed
  /// with evidence or portal reference.
  static bool canConfirm(Milestone milestone) {
    return milestone.status == MilestoneStatus.submitted;
  }
}
