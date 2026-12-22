import '../../domain/models/task.dart';
import '../supabase_client.dart';

/// Supabase-backed repository for tasks and trusted workflow RPCs.
class SupabaseTaskRepository {
  const SupabaseTaskRepository();

  Future<List<HackTask>> fetchTasks() async {
    final rows = await supabase
        .from('tasks')
        .select(
          '*, '
          'task_assignees(user_id), '
          'task_checklist_items(id, title, is_completed, sort_order), '
          'task_dependencies!task_dependencies_task_id_fkey('
          'depends_on_task_id), '
          'task_reviews('
          'id, task_id, reviewer_id, decision, comment, created_at), '
          'handoff_acknowledgements('
          'id, task_id, recipient_id, status, note, acknowledged_at)',
        )
        .order('created_at', ascending: false);

    return [for (final row in rows) _taskFromMap(row)];
  }

  Future<HackTask> createTask(HackTask task, String callerId) async {
    final inserted = await supabase
        .from('tasks')
        .insert({
          'hackathon_id': task.hackathonId,
          'milestone_id': task.milestoneId,
          'title': task.title,
          'description': task.description,
          'created_by': callerId,
          'reviewer_id': task.reviewerId,
          'downstream_recipient_id': task.downstreamRecipientId,
          'status': _statusToDb(task.status),
          'priority': task.priority.name,
          'due_at': task.dueAt?.toUtc().toIso8601String(),
          'timezone': task.timezone,
          'handoff_notes': task.handoffNotes,
          'linked_branch': task.linkedBranch,
          'pull_request_url': task.pullRequestUrl,
        })
        .select()
        .single();

    final taskId = inserted['id'] as String;

    if (task.assigneeIds.isNotEmpty) {
      await supabase.from('task_assignees').insert([
        for (final uid in task.assigneeIds)
          {'task_id': taskId, 'user_id': uid, 'assigned_by': callerId},
      ]);
    }

    if (task.checklist.isNotEmpty) {
      await supabase.from('task_checklist_items').insert([
        for (var i = 0; i < task.checklist.length; i++)
          {
            'task_id': taskId,
            'title': task.checklist[i].title,
            'is_completed': task.checklist[i].isCompleted,
            'sort_order': i,
          },
      ]);
    }

    return task.copyWith(id: taskId);
  }

  Future<void> updateTaskStatus({
    required String taskId,
    required TaskStatus status,
  }) async {
    await supabase.from('tasks').update({
      'status': _statusToDb(status),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', taskId);
  }

  Future<void> toggleChecklistItem({
    required String itemId,
    required bool isCompleted,
    required String userId,
  }) async {
    await supabase.from('task_checklist_items').update({
      'is_completed': isCompleted,
      'completed_by': isCompleted ? userId : null,
      'completed_at':
          isCompleted ? DateTime.now().toUtc().toIso8601String() : null,
    }).eq('id', itemId);
  }

  Future<void> addDependency({
    required String taskId,
    required String dependsOnTaskId,
    required String callerId,
  }) async {
    await supabase.from('task_dependencies').insert({
      'task_id': taskId,
      'depends_on_task_id': dependsOnTaskId,
      'created_by': callerId,
    });
  }

  Future<Map<String, dynamic>> submitTaskForReview({
    required String taskId,
    String? handoffNotes,
    String? linkedBranch,
    String? pullRequestUrl,
  }) async {
    final params = <String, dynamic>{'p_task_id': taskId};
    if (handoffNotes != null) params['p_handoff_notes'] = handoffNotes;
    if (linkedBranch != null) params['p_linked_branch'] = linkedBranch;
    if (pullRequestUrl != null) params['p_pull_request_url'] = pullRequestUrl;

    final result = await supabase.rpc<Map<String, dynamic>>(
      'submit_task_for_review',
      params: params,
    );
    if (result.containsKey('error')) {
      throw StateError(
        result['message'] as String? ?? 'Submit for review failed',
      );
    }
    return result;
  }

  Future<Map<String, dynamic>> reviewTask({
    required String taskId,
    required ReviewDecision decision,
    required String comment,
  }) async {
    final params = <String, dynamic>{
      'p_task_id': taskId,
      'p_decision': _decisionToDb(decision),
    };
    if (comment.isNotEmpty) params['p_comment'] = comment;

    final result = await supabase.rpc<Map<String, dynamic>>(
      'review_task',
      params: params,
    );
    if (result.containsKey('error')) {
      throw StateError(result['message'] as String? ?? 'Review failed');
    }
    return result;
  }

  Future<Map<String, dynamic>> acknowledgeHandoff({
    required String taskId,
    required HandoffAckStatus status,
    String? note,
  }) async {
    final params = <String, dynamic>{
      'p_task_id': taskId,
      'p_status': status.name,
    };
    if (note != null && note.isNotEmpty) params['p_note'] = note;

    final result = await supabase.rpc<Map<String, dynamic>>(
      'acknowledge_handoff',
      params: params,
    );
    if (result.containsKey('error')) {
      throw StateError(
        result['message'] as String? ?? 'Handoff acknowledgement failed',
      );
    }
    return result;
  }

  static HackTask _taskFromMap(Map<String, dynamic> map) {
    final assigneeRows = (map['task_assignees'] as List<dynamic>?) ?? const [];
    final checklistRows =
        (map['task_checklist_items'] as List<dynamic>?) ?? const [];
    final depRows = (map['task_dependencies'] as List<dynamic>?) ?? const [];
    final reviewRows = (map['task_reviews'] as List<dynamic>?) ?? const [];
    final ackRows =
        (map['handoff_acknowledgements'] as List<dynamic>?) ?? const [];

    final sortedChecklist = List<Map<String, dynamic>>.from(
      checklistRows.whereType<Map<String, dynamic>>(),
    )..sort(
        (a, b) => ((a['sort_order'] as num?) ?? 0)
            .compareTo((b['sort_order'] as num?) ?? 0),
      );

    HandoffAcknowledgement? latestAck;
    if (ackRows.isNotEmpty) {
      final last = ackRows.last as Map<String, dynamic>;
      latestAck = HandoffAcknowledgement(
        id: last['id'] as String,
        taskId: last['task_id'] as String,
        recipientId: last['recipient_id'] as String,
        status: HandoffAckStatus.values.firstWhere(
          (e) => e.name == last['status'],
          orElse: () => HandoffAckStatus.pending,
        ),
        note: last['note'] as String?,
        acknowledgedAt: _parseDate(last['acknowledged_at']),
      );
    }

    return HackTask(
      id: map['id'] as String,
      hackathonId: map['hackathon_id'] as String,
      milestoneId: map['milestone_id'] as String?,
      title: map['title'] as String? ?? '',
      description: map['description'] as String?,
      status: _statusFromDb(map['status'] as String?),
      priority: TaskPriority.values.firstWhere(
        (e) => e.name == map['priority'],
        orElse: () => TaskPriority.normal,
      ),
      creatorId: map['created_by'] as String? ?? '',
      reviewerId: map['reviewer_id'] as String?,
      assigneeIds: [
        for (final row in assigneeRows)
          if (row is Map<String, dynamic> && row['user_id'] is String)
            row['user_id'] as String,
      ],
      downstreamRecipientId: map['downstream_recipient_id'] as String?,
      dueAt: _parseDate(map['due_at']),
      timezone: map['timezone'] as String? ?? 'UTC',
      handoffNotes: map['handoff_notes'] as String?,
      linkedBranch: map['linked_branch'] as String?,
      pullRequestUrl: map['pull_request_url'] as String?,
      checklist: [
        for (final item in sortedChecklist)
          ChecklistItem(
            id: item['id'] as String,
            title: item['title'] as String? ?? '',
            isCompleted: item['is_completed'] as bool? ?? false,
          ),
      ],
      dependsOnTaskIds: [
        for (final dep in depRows)
          if (dep is Map<String, dynamic> &&
              dep['depends_on_task_id'] is String)
            dep['depends_on_task_id'] as String,
      ],
      reviews: [
        for (final rev in reviewRows)
          if (rev is Map<String, dynamic>)
            TaskReview(
              id: rev['id'] as String,
              taskId: rev['task_id'] as String,
              reviewerId: rev['reviewer_id'] as String,
              decision: _decisionFromDb(rev['decision'] as String?),
              comment: rev['comment'] as String? ?? '',
              createdAt:
                  _parseDate(rev['created_at']) ?? DateTime.now().toUtc(),
            ),
      ],
      handoffAck: latestAck,
      createdAt: _parseDate(map['created_at']) ?? DateTime.now().toUtc(),
      updatedAt: _parseDate(map['updated_at']) ?? DateTime.now().toUtc(),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toUtc();
    }
    return null;
  }

  static String _statusToDb(TaskStatus status) {
    switch (status) {
      case TaskStatus.backlog:
        return 'backlog';
      case TaskStatus.ready:
        return 'ready';
      case TaskStatus.inProgress:
        return 'in_progress';
      case TaskStatus.blocked:
        return 'blocked';
      case TaskStatus.readyForReview:
        return 'ready_for_review';
      case TaskStatus.changesRequested:
        return 'changes_requested';
      case TaskStatus.approved:
        return 'approved';
      case TaskStatus.done:
        return 'done';
    }
  }

  static TaskStatus _statusFromDb(String? status) {
    switch (status) {
      case 'backlog':
        return TaskStatus.backlog;
      case 'ready':
        return TaskStatus.ready;
      case 'in_progress':
        return TaskStatus.inProgress;
      case 'blocked':
        return TaskStatus.blocked;
      case 'ready_for_review':
        return TaskStatus.readyForReview;
      case 'changes_requested':
        return TaskStatus.changesRequested;
      case 'approved':
        return TaskStatus.approved;
      case 'done':
        return TaskStatus.done;
      default:
        return TaskStatus.backlog;
    }
  }

  static String _decisionToDb(ReviewDecision decision) {
    switch (decision) {
      case ReviewDecision.approved:
        return 'approved';
      case ReviewDecision.changesRequested:
        return 'changes_requested';
      case ReviewDecision.blocked:
        return 'blocked';
    }
  }

  static ReviewDecision _decisionFromDb(String? decision) {
    switch (decision) {
      case 'approved':
        return ReviewDecision.approved;
      case 'changes_requested':
        return ReviewDecision.changesRequested;
      case 'blocked':
        return ReviewDecision.blocked;
      default:
        return ReviewDecision.changesRequested;
    }
  }
}
