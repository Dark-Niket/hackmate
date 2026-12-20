import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/repositories.dart';
import '../../data/supabase_client.dart';
import '../../domain/models/models.dart';
import '../../domain/services/dependency_graph.dart';
import '../../domain/services/state_machine.dart';

// ---------------------------------------------------------------------------
// Repository providers (overridable in tests or production)
// ---------------------------------------------------------------------------

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(),
);

final hackathonRepositoryProvider = Provider<HackathonRepository>(
  (ref) => const MockHackathonRepository(),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => const MockTaskRepository(),
);

final gitRepositoryProvider = Provider<GitRepository>(
  (ref) => const MockGitRepository(),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => const MockNotificationRepository(),
);

// ---------------------------------------------------------------------------
// Theme & Auth
// ---------------------------------------------------------------------------

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setThemeMode(ThemeMode mode) {
    state = mode;
  }

  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class AuthNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    return ref.watch(authRepositoryProvider).getCurrentUser();
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    try {
      final profile = await ref.read(authRepositoryProvider).signInWithGoogle();
      state = AsyncData(profile);
    } catch (error) {
      state = AsyncError(error, StackTrace.current);
    }
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).signOut();
      state = const AsyncData(null);
    } catch (error) {
      state = AsyncError(error, StackTrace.current);
    }
  }

  void updateProfile(UserProfile profile) {
    state = AsyncData(profile);
  }
}

final authUserProvider = AsyncNotifierProvider<AuthNotifier, UserProfile?>(
  AuthNotifier.new,
);

// ---------------------------------------------------------------------------
// Hackathons & Milestones
// ---------------------------------------------------------------------------

class HackathonsNotifier extends Notifier<List<Hackathon>> {
  @override
  List<Hackathon> build() => List<Hackathon>.from(
        ref.watch(hackathonRepositoryProvider).getHackathons(),
      );

  void addHackathon(Hackathon hackathon) {
    state = [...state, hackathon];
  }

  void updateHackathon(Hackathon updated) {
    state = [
      for (final item in state)
        if (item.id == updated.id) updated else item,
    ];
  }
}

final hackathonsProvider =
    NotifierProvider<HackathonsNotifier, List<Hackathon>>(
  HackathonsNotifier.new,
);

class MilestonesNotifier extends Notifier<List<Milestone>> {
  @override
  List<Milestone> build() => List<Milestone>.from(
        ref.watch(hackathonRepositoryProvider).getMilestones(),
      );

  void addMilestone(Milestone milestone) {
    state = [...state, milestone];
  }

  void updateMilestone(Milestone updated) {
    state = [
      for (final item in state)
        if (item.id == updated.id) updated else item,
    ];
  }
}

final milestonesProvider =
    NotifierProvider<MilestonesNotifier, List<Milestone>>(
  MilestonesNotifier.new,
);

// ---------------------------------------------------------------------------
// Tasks & Workflow Actions
// ---------------------------------------------------------------------------

class TasksNotifier extends Notifier<List<HackTask>> {
  @override
  List<HackTask> build() =>
      List<HackTask>.from(ref.watch(taskRepositoryProvider).getTasks());

  void createTask(HackTask task) {
    state = [...state, task];
  }

  void toggleChecklistItem(String taskId, String itemId) {
    final now = DateTime.now().toUtc();
    state = [
      for (final task in state)
        if (task.id == taskId)
          task.copyWith(
            checklist: [
              for (final item in task.checklist)
                if (item.id == itemId)
                  item.copyWith(isCompleted: !item.isCompleted)
                else
                  item,
            ],
            updatedAt: now,
          )
        else
          task,
    ];
  }

  Future<void> submitForReview({
    required String taskId,
    String? handoffNotes,
    String? linkedBranch,
    String? pullRequestUrl,
  }) async {
    final index = state.indexWhere((t) => t.id == taskId);
    if (index == -1) {
      throw StateError('Task not found: $taskId');
    }
    final task = state[index];
    if (!TaskStateMachine.canSubmitForReview(task)) {
      throw StateError(
        'Task cannot be submitted for review until checklist is complete and '
        'task is unblocked.',
      );
    }

    final params = <String, dynamic>{'task_id': taskId};
    if (handoffNotes != null) params['handoff_notes'] = handoffNotes;
    if (linkedBranch != null) params['linked_branch'] = linkedBranch;
    if (pullRequestUrl != null) params['pull_request_url'] = pullRequestUrl;

    final result = await supabase.rpc<Map<String, dynamic>>(
      'submit_task_for_review',
      params: params,
    );

    final data = result;
    if (data.containsKey('error')) {
      throw StateError(
        data['message'] as String? ?? 'Submit for review failed',
      );
    }

    final updated = task.copyWith(
      status: TaskStatus.readyForReview,
      handoffNotes: handoffNotes ?? task.handoffNotes,
      linkedBranch: linkedBranch ?? task.linkedBranch,
      pullRequestUrl: pullRequestUrl ?? task.pullRequestUrl,
      updatedAt: DateTime.now().toUtc(),
    );

    state = [
      for (final t in state)
        if (t.id == taskId) updated else t,
    ];
  }

  Future<void> reviewTask({
    required String taskId,
    required ReviewDecision decision,
    required String comment,
    bool allowSelfApprovalOverride = false,
  }) async {
    final caller = ref.read(authUserProvider).valueOrNull;
    if (caller == null) {
      throw StateError('Authentication required to review tasks.');
    }

    final index = state.indexWhere((t) => t.id == taskId);
    if (index == -1) {
      throw StateError('Task not found: $taskId');
    }
    final task = state[index];

    if (decision == ReviewDecision.approved &&
        task.assigneeIds.contains(caller.id) &&
        !allowSelfApprovalOverride) {
      throw StateError('Self-approval is not allowed by default.');
    }

    final reviewParams = <String, dynamic>{
      'task_id': taskId,
      'decision': decision.name,
    };
    if (comment.isNotEmpty) reviewParams['comment'] = comment;

    final result = await supabase.rpc<Map<String, dynamic>>(
      'review_task',
      params: reviewParams,
    );

    final data = result;
    if (data.containsKey('error')) {
      throw StateError(data['message'] as String? ?? 'Review failed');
    }

    final now = DateTime.now().toUtc();
    final newStatus = TaskStatus.values.firstWhere(
      (s) =>
          s.name ==
          (data['status'] as String? ??
              TaskStateMachine.applyReview(task, decision).name),
      orElse: () => TaskStateMachine.applyReview(task, decision),
    );
    final review = TaskReview(
      id: 'rev-${now.microsecondsSinceEpoch}',
      taskId: task.id,
      reviewerId: caller.id,
      decision: decision,
      comment: comment,
      createdAt: now,
    );

    final reviewedTask = task.copyWith(
      status: newStatus,
      reviews: [...task.reviews, review],
      updatedAt: now,
    );

    final intermediate = [
      for (final t in state)
        if (t.id == taskId) reviewedTask else t,
    ];

    if (decision != ReviewDecision.approved) {
      state = intermediate;
      return;
    }

    final byId = <String, HackTask>{
      for (final t in intermediate) t.id: t,
    };

    state = [
      for (final t in intermediate)
        if (t.status == TaskStatus.blocked &&
            t.dependsOnTaskIds.contains(taskId) &&
            DependencyGraph.isUnlocked(task: t, byId: byId))
          t.copyWith(
            status: TaskStatus.ready,
            updatedAt: now,
          )
        else
          t,
    ];
  }

  Future<void> acknowledgeHandoff({
    required String taskId,
    required HandoffAckStatus status,
    String? note,
  }) async {
    final caller = ref.read(authUserProvider).valueOrNull;
    if (caller == null) {
      throw StateError('Authentication required to acknowledge handoff.');
    }

    final ackParams = <String, dynamic>{
      'task_id': taskId,
      'status': status.name,
    };
    if (note != null && note.isNotEmpty) ackParams['note'] = note;

    final result = await supabase.rpc<Map<String, dynamic>>(
      'acknowledge_handoff',
      params: ackParams,
    );

    final data = result;
    if (data.containsKey('error')) {
      throw StateError(
        data['message'] as String? ?? 'Handoff acknowledgement failed',
      );
    }

    final now = DateTime.now().toUtc();
    state = [
      for (final task in state)
        if (task.id == taskId)
          task.copyWith(
            handoffAck: HandoffAcknowledgement(
              id: 'ack-${now.microsecondsSinceEpoch}',
              taskId: task.id,
              recipientId: caller.id,
              status: status,
              note: note,
              acknowledgedAt: now,
            ),
            updatedAt: now,
          )
        else
          task,
    ];
  }

  void addDependency({
    required String taskId,
    required String dependsOnTaskId,
  }) {
    if (DependencyGraph.wouldCreateCycle(
      tasks: state,
      taskId: taskId,
      dependsOnTaskId: dependsOnTaskId,
    )) {
      throw ArgumentError('Adding this dependency would create a cycle.');
    }

    final now = DateTime.now().toUtc();
    final updatedTasks = [
      for (final task in state)
        if (task.id == taskId &&
            !task.dependsOnTaskIds.contains(dependsOnTaskId))
          task.copyWith(
            dependsOnTaskIds: [...task.dependsOnTaskIds, dependsOnTaskId],
            updatedAt: now,
          )
        else
          task,
    ];

    final byId = <String, HackTask>{
      for (final t in updatedTasks) t.id: t,
    };

    state = [
      for (final task in updatedTasks)
        if (task.id == taskId &&
            task.status != TaskStatus.approved &&
            task.status != TaskStatus.done &&
            !DependencyGraph.isUnlocked(task: task, byId: byId))
          task.copyWith(status: TaskStatus.blocked, updatedAt: now)
        else
          task,
    ];
  }
}

final tasksProvider = NotifierProvider<TasksNotifier, List<HackTask>>(
  TasksNotifier.new,
);

// ---------------------------------------------------------------------------
// Git Activity, Team & Notifications
// ---------------------------------------------------------------------------

final gitSummaryProvider = Provider<GitRepositorySummary>(
  (ref) => ref.watch(gitRepositoryProvider).getRepositorySummary(),
);

final gitEventsProvider = Provider<List<GitEvent>>(
  (ref) => ref.watch(gitRepositoryProvider).getRecentEvents(),
);

final teamMembersProvider = Provider<List<TeamMember>>(
  (ref) => ref.watch(authRepositoryProvider).getTeamMembers(),
);

class NotificationsNotifier extends Notifier<List<NotificationItem>> {
  @override
  List<NotificationItem> build() => List<NotificationItem>.from(
        ref.watch(notificationRepositoryProvider).getNotifications(),
      );

  void markRead(String notificationId) {
    state = [
      for (final item in state)
        if (item.id == notificationId) item.copyWith(isRead: true) else item,
    ];
  }

  void markAllRead() {
    state = [
      for (final item in state)
        if (!item.isRead) item.copyWith(isRead: true) else item,
    ];
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, List<NotificationItem>>(
  NotificationsNotifier.new,
);

class SelectedTaskIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? taskId) {
    state = taskId;
  }
}

final selectedTaskIdProvider =
    NotifierProvider<SelectedTaskIdNotifier, String?>(
  SelectedTaskIdNotifier.new,
);
