import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/repositories.dart';
import '../../domain/models/models.dart';
import '../../domain/services/dependency_graph.dart';
import '../../domain/services/state_machine.dart';

// ---------------------------------------------------------------------------
// Repository providers (overridable in tests or production)
// ---------------------------------------------------------------------------

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => const MockAuthRepository(),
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

class AuthNotifier extends Notifier<UserProfile?> {
  @override
  UserProfile? build() => ref.watch(authRepositoryProvider).getCurrentUser();

  void signIn(UserProfile profile) {
    state = profile;
  }

  void signOut() {
    state = null;
  }

  void updateProfile(UserProfile profile) {
    state = profile;
  }
}

final authUserProvider = NotifierProvider<AuthNotifier, UserProfile?>(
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

  void submitForReview({
    required String taskId,
    String? handoffNotes,
    String? linkedBranch,
    String? pullRequestUrl,
  }) {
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

  void reviewTask({
    required String taskId,
    required ReviewDecision decision,
    required String comment,
    bool allowSelfApprovalOverride = false,
  }) {
    final caller = ref.read(authUserProvider);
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

    final now = DateTime.now().toUtc();
    final newStatus = TaskStateMachine.applyReview(task, decision);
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

  void acknowledgeHandoff({
    required String taskId,
    required HandoffAckStatus status,
    String? note,
  }) {
    final caller = ref.read(authUserProvider);
    if (caller == null) {
      throw StateError('Authentication required to acknowledge handoff.');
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
