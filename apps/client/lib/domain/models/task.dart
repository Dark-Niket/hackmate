/// Workflow status for a hackathon task.
enum TaskStatus {
  backlog,
  ready,
  inProgress,
  blocked,
  readyForReview,
  changesRequested,
  approved,
  done,
}

/// Priority level for a hackathon task.
enum TaskPriority {
  low,
  normal,
  high,
  urgent,
}

/// Human review decision recorded on a task.
enum ReviewDecision {
  approved,
  changesRequested,
  blocked,
}

/// Acknowledgement state for a downstream handoff.
enum HandoffAckStatus {
  pending,
  acknowledged,
  declined,
}

/// A single acceptance criterion item on a task.
class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.title,
    required this.isCompleted,
  });

  final String id;
  final String title;
  final bool isCompleted;

  /// Returns a copy of this [ChecklistItem] with the given fields replaced.
  ChecklistItem copyWith({
    String? id,
    String? title,
    bool? isCompleted,
  }) {
    return ChecklistItem(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Immutable review record for a task.
class TaskReview {
  const TaskReview({
    required this.id,
    required this.taskId,
    required this.reviewerId,
    required this.decision,
    required this.comment,
    required this.createdAt,
  });

  final String id;
  final String taskId;
  final String reviewerId;
  final ReviewDecision decision;
  final String comment;
  final DateTime createdAt;
}

/// Handoff acknowledgement record from a downstream recipient.
///
/// Acknowledgement is distinct from approval and records that the recipient
/// has seen and accepted responsibility for the next action.
class HandoffAcknowledgement {
  const HandoffAcknowledgement({
    required this.id,
    required this.taskId,
    required this.recipientId,
    required this.status,
    this.note,
    this.acknowledgedAt,
  });

  final String id;
  final String taskId;
  final String recipientId;
  final HandoffAckStatus status;
  final String? note;
  final DateTime? acknowledgedAt;
}

/// A deliverable task within a hackathon, optionally linked to a milestone.
class HackTask {
  const HackTask({
    required this.id,
    required this.hackathonId,
    this.milestoneId,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    required this.creatorId,
    this.reviewerId,
    required this.assigneeIds,
    this.downstreamRecipientId,
    this.dueAt,
    required this.timezone,
    this.handoffNotes,
    this.linkedBranch,
    this.pullRequestUrl,
    required this.checklist,
    required this.dependsOnTaskIds,
    required this.reviews,
    this.handoffAck,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String hackathonId;
  final String? milestoneId;
  final String title;
  final String? description;
  final TaskStatus status;
  final TaskPriority priority;
  final String creatorId;
  final String? reviewerId;
  final List<String> assigneeIds;
  final String? downstreamRecipientId;
  final DateTime? dueAt;
  final String timezone;
  final String? handoffNotes;
  final String? linkedBranch;
  final String? pullRequestUrl;
  final List<ChecklistItem> checklist;
  final List<String> dependsOnTaskIds;
  final List<TaskReview> reviews;
  final HandoffAcknowledgement? handoffAck;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Returns a copy of this [HackTask] with the given fields replaced.
  HackTask copyWith({
    String? id,
    String? hackathonId,
    String? milestoneId,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    String? creatorId,
    String? reviewerId,
    List<String>? assigneeIds,
    String? downstreamRecipientId,
    DateTime? dueAt,
    String? timezone,
    String? handoffNotes,
    String? linkedBranch,
    String? pullRequestUrl,
    List<ChecklistItem>? checklist,
    List<String>? dependsOnTaskIds,
    List<TaskReview>? reviews,
    HandoffAcknowledgement? handoffAck,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HackTask(
      id: id ?? this.id,
      hackathonId: hackathonId ?? this.hackathonId,
      milestoneId: milestoneId ?? this.milestoneId,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      creatorId: creatorId ?? this.creatorId,
      reviewerId: reviewerId ?? this.reviewerId,
      assigneeIds: assigneeIds ?? this.assigneeIds,
      downstreamRecipientId:
          downstreamRecipientId ?? this.downstreamRecipientId,
      dueAt: dueAt ?? this.dueAt,
      timezone: timezone ?? this.timezone,
      handoffNotes: handoffNotes ?? this.handoffNotes,
      linkedBranch: linkedBranch ?? this.linkedBranch,
      pullRequestUrl: pullRequestUrl ?? this.pullRequestUrl,
      checklist: checklist ?? this.checklist,
      dependsOnTaskIds: dependsOnTaskIds ?? this.dependsOnTaskIds,
      reviews: reviews ?? this.reviews,
      handoffAck: handoffAck ?? this.handoffAck,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
