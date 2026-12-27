import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/repositories.dart';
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

final supabaseHackathonRepositoryProvider =
    Provider<SupabaseHackathonRepository>(
  (ref) => const SupabaseHackathonRepository(),
);

final supabaseTaskRepositoryProvider = Provider<SupabaseTaskRepository>(
  (ref) => const SupabaseTaskRepository(),
);

final supabaseGitRepositoryProvider = Provider<SupabaseGitRepository>(
  (ref) => const SupabaseGitRepository(),
);

final supabaseNotificationRepositoryProvider =
    Provider<SupabaseNotificationRepository>(
  (ref) => const SupabaseNotificationRepository(),
);

/// Overridden in `main.dart` with a live [SharedPreferences] instance.
/// Defaults to `null` in tests for safe in-memory fallback.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

// ---------------------------------------------------------------------------
// Theme & Auth
// ---------------------------------------------------------------------------

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'hackmate.theme_mode';

  @override
  ThemeMode build() {
    final stored = ref.read(sharedPreferencesProvider)?.getString(_key);
    return ThemeMode.values.where((m) => m.name == stored).firstOrNull ??
        ThemeMode.system;
  }

  void setThemeMode(ThemeMode mode) {
    state = mode;
    unawaited(ref.read(sharedPreferencesProvider)?.setString(_key, mode.name));
  }

  void toggle() {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    setThemeMode(next);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Whether Material You wallpaper-derived dynamic color is enabled.
class DynamicColorNotifier extends Notifier<bool> {
  static const _key = 'hackmate.use_dynamic_color';

  @override
  bool build() => ref.read(sharedPreferencesProvider)?.getBool(_key) ?? true;

  void setEnabled(bool enabled) {
    state = enabled;
    unawaited(ref.read(sharedPreferencesProvider)?.setBool(_key, enabled));
  }
}

final useDynamicColorProvider = NotifierProvider<DynamicColorNotifier, bool>(
  DynamicColorNotifier.new,
);

/// Selected seed palette when Material You dynamic color is disabled or
/// unavailable.
class ThemePaletteNotifier extends Notifier<AppThemePalette> {
  static const _key = 'hackmate.theme_palette';

  @override
  AppThemePalette build() {
    final stored = ref.read(sharedPreferencesProvider)?.getString(_key);
    return AppThemePalette.values.where((p) => p.name == stored).firstOrNull ??
        AppThemePalette.indigo;
  }

  void setPalette(AppThemePalette palette) {
    state = palette;
    unawaited(
      ref.read(sharedPreferencesProvider)?.setString(_key, palette.name),
    );
  }
}

final themePaletteProvider =
    NotifierProvider<ThemePaletteNotifier, AppThemePalette>(
  ThemePaletteNotifier.new,
);

/// Controls whether advanced developer/Git/review workflows are shown.
/// Defaults to `false` (Simple / Vibe Mode).
class DeveloperModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setEnabled(bool enabled) {
    state = enabled;
  }
}

final developerModeProvider = NotifierProvider<DeveloperModeNotifier, bool>(
  DeveloperModeNotifier.new,
);

class AuthNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    return ref.watch(authRepositoryProvider).restoreSession();
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    try {
      final profile = await ref.read(authRepositoryProvider).signInWithEmail(
            email: email,
            password: password,
          );
      state = AsyncData(profile);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    state = const AsyncLoading();
    try {
      final profile = await ref.read(authRepositoryProvider).signUpWithEmail(
            email: email,
            password: password,
            displayName: displayName,
          );
      state = AsyncData(profile);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    try {
      final profile = await ref.read(authRepositoryProvider).signInWithGoogle();
      state = AsyncData(profile);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<UserProfile?> attemptLightweightGoogleSignIn() async {
    final profile =
        await ref.read(authRepositoryProvider).attemptLightweightGoogleSignIn();
    if (profile != null) {
      state = AsyncData(profile);
    }
    return profile;
  }

  Future<void> signOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } finally {
      state = const AsyncData(null);
    }
  }

  void updateProfile(UserProfile profile) {
    state = AsyncData(profile);
  }
}

final authUserProvider = AsyncNotifierProvider<AuthNotifier, UserProfile?>(
  AuthNotifier.new,
);

/// Keeps `/sign-in` active while the post-login Lottie celebration plays.
class LoginAnimationNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setPlaying(bool playing) => state = playing;
}

final loginAnimationProvider = NotifierProvider<LoginAnimationNotifier, bool>(
  LoginAnimationNotifier.new,
);

/// True when running in Demo Workspace or when Supabase client key is not
/// configured (e.g. offline/tests).
final isDemoSessionProvider = Provider<bool>((ref) {
  final user = ref.watch(authUserProvider).valueOrNull;
  if (user == null || user.id == 'demo-user') return true;
  if (AppConfig.supabasePublishableKey.isEmpty) return true;
  return false;
});

// ---------------------------------------------------------------------------
// Hackathons & Milestones
// ---------------------------------------------------------------------------

class HackathonsNotifier extends Notifier<List<Hackathon>> {
  @override
  List<Hackathon> build() {
    final isDemo = ref.watch(isDemoSessionProvider);
    if (!isDemo) {
      unawaited(_hydrateFromSupabase());
      return const <Hackathon>[];
    }
    return List<Hackathon>.from(
      ref.watch(hackathonRepositoryProvider).getHackathons(),
    );
  }

  Future<void> _hydrateFromSupabase() async {
    try {
      final remote =
          await ref.read(supabaseHackathonRepositoryProvider).fetchHackathons();
      state = remote;
    } catch (_) {
      // Keep current state if offline or unavailable.
    }
  }

  Future<Hackathon> addHackathon(Hackathon hackathon) async {
    state = [...state, hackathon];
    if (!ref.read(isDemoSessionProvider)) {
      final user = ref.read(authUserProvider).valueOrNull;
      if (user != null) {
        final created = await ref
            .read(supabaseHackathonRepositoryProvider)
            .createHackathon(hackathon, user.id);
        state = [
          for (final item in state)
            if (item.id == hackathon.id) created else item,
        ];
        return created;
      }
    }
    return hackathon;
  }

  Future<void> updateHackathon(Hackathon updated) async {
    state = [
      for (final item in state)
        if (item.id == updated.id) updated else item,
    ];
    if (!ref.read(isDemoSessionProvider)) {
      await ref
          .read(supabaseHackathonRepositoryProvider)
          .updateHackathon(updated);
    }
  }
}

final hackathonsProvider =
    NotifierProvider<HackathonsNotifier, List<Hackathon>>(
  HackathonsNotifier.new,
);

class MilestonesNotifier extends Notifier<List<Milestone>> {
  @override
  List<Milestone> build() {
    final isDemo = ref.watch(isDemoSessionProvider);
    if (!isDemo) {
      unawaited(_hydrateFromSupabase());
      return const <Milestone>[];
    }
    return List<Milestone>.from(
      ref.watch(hackathonRepositoryProvider).getMilestones(),
    );
  }

  Future<void> _hydrateFromSupabase() async {
    try {
      final remote =
          await ref.read(supabaseHackathonRepositoryProvider).fetchMilestones();
      state = remote;
    } catch (_) {
      // Keep current state if offline or unavailable.
    }
  }

  Future<void> addMilestone(Milestone milestone) async {
    state = [...state, milestone];
    if (!ref.read(isDemoSessionProvider)) {
      final created = await ref
          .read(supabaseHackathonRepositoryProvider)
          .createMilestone(milestone);
      state = [
        for (final item in state)
          if (item.id == milestone.id) created else item,
      ];
    }
  }

  Future<void> updateMilestone(Milestone updated) async {
    state = [
      for (final item in state)
        if (item.id == updated.id) updated else item,
    ];
    if (!ref.read(isDemoSessionProvider)) {
      await ref
          .read(supabaseHackathonRepositoryProvider)
          .updateMilestone(updated);
    }
  }

  Future<void> recordSubmission({
    required Milestone milestone,
    required MilestoneStatus targetStatus,
    String? evidenceUrl,
    String? confirmationReference,
  }) async {
    if (!ref.read(isDemoSessionProvider)) {
      await ref
          .read(supabaseHackathonRepositoryProvider)
          .recordMilestoneSubmission(
            milestoneId: milestone.id,
            status: targetStatus,
            evidenceUrl: evidenceUrl,
            confirmationReference: confirmationReference,
          );
    }

    final updated = milestone.copyWith(
      status: targetStatus,
      submittedAt: targetStatus == MilestoneStatus.submitted
          ? DateTime.now().toUtc()
          : milestone.submittedAt,
      evidenceUrl: evidenceUrl ?? milestone.evidenceUrl,
      confirmationReference:
          confirmationReference ?? milestone.confirmationReference,
    );
    state = [
      for (final item in state)
        if (item.id == milestone.id) updated else item,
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
  List<HackTask> build() {
    final isDemo = ref.watch(isDemoSessionProvider);
    if (!isDemo) {
      unawaited(_hydrateFromSupabase());
      return const <HackTask>[];
    }
    return List<HackTask>.from(
      ref.watch(taskRepositoryProvider).getTasks(),
    );
  }

  Future<void> _hydrateFromSupabase() async {
    try {
      final remote =
          await ref.read(supabaseTaskRepositoryProvider).fetchTasks();
      state = remote;
    } catch (_) {
      // Keep current state if offline or unavailable.
    }
  }

  Future<void> createTask(HackTask task) async {
    state = [...state, task];
    if (!ref.read(isDemoSessionProvider)) {
      final caller = ref.read(authUserProvider).valueOrNull;
      if (caller != null) {
        final created = await ref
            .read(supabaseTaskRepositoryProvider)
            .createTask(task, caller.id);
        state = [
          for (final item in state)
            if (item.id == task.id) created else item,
        ];
      }
    }
  }

  Future<void> setSimpleStatus(String taskId, TaskStatus newStatus) async {
    final now = DateTime.now().toUtc();
    state = [
      for (final task in state)
        if (task.id == taskId)
          task.copyWith(status: newStatus, updatedAt: now)
        else
          task,
    ];
    if (!ref.read(isDemoSessionProvider)) {
      await ref
          .read(supabaseTaskRepositoryProvider)
          .updateTaskStatus(taskId: taskId, status: newStatus);
    }
  }

  Future<void> toggleChecklistItem(String taskId, String itemId) async {
    final now = DateTime.now().toUtc();
    bool? nextCompleted;
    state = [
      for (final task in state)
        if (task.id == taskId)
          task.copyWith(
            checklist: [
              for (final item in task.checklist)
                if (item.id == itemId)
                  (() {
                    nextCompleted = !item.isCompleted;
                    return item.copyWith(isCompleted: nextCompleted);
                  })()
                else
                  item,
            ],
            updatedAt: now,
          )
        else
          task,
    ];

    if (!ref.read(isDemoSessionProvider) && nextCompleted != null) {
      final caller = ref.read(authUserProvider).valueOrNull;
      if (caller != null) {
        await ref.read(supabaseTaskRepositoryProvider).toggleChecklistItem(
              itemId: itemId,
              isCompleted: nextCompleted!,
              userId: caller.id,
            );
      }
    }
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

    if (!ref.read(isDemoSessionProvider)) {
      await ref.read(supabaseTaskRepositoryProvider).submitTaskForReview(
            taskId: taskId,
            handoffNotes: handoffNotes,
            linkedBranch: linkedBranch,
            pullRequestUrl: pullRequestUrl,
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

    String? serverStatus;
    if (!ref.read(isDemoSessionProvider)) {
      final data = await ref.read(supabaseTaskRepositoryProvider).reviewTask(
            taskId: taskId,
            decision: decision,
            comment: comment,
          );
      serverStatus = data['status'] as String?;
    }

    final now = DateTime.now().toUtc();
    final newStatus = TaskStatus.values.firstWhere(
      (s) =>
          s.name ==
          (serverStatus ?? TaskStateMachine.applyReview(task, decision).name),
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

    if (!ref.read(isDemoSessionProvider)) {
      await ref.read(supabaseTaskRepositoryProvider).acknowledgeHandoff(
            taskId: taskId,
            status: status,
            note: note,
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

  Future<void> addDependency({
    required String taskId,
    required String dependsOnTaskId,
  }) async {
    if (DependencyGraph.wouldCreateCycle(
      tasks: state,
      taskId: taskId,
      dependsOnTaskId: dependsOnTaskId,
    )) {
      throw ArgumentError('Adding this dependency would create a cycle.');
    }

    if (!ref.read(isDemoSessionProvider)) {
      final caller = ref.read(authUserProvider).valueOrNull;
      if (caller != null) {
        await ref.read(supabaseTaskRepositoryProvider).addDependency(
              taskId: taskId,
              dependsOnTaskId: dependsOnTaskId,
              callerId: caller.id,
            );
      }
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

final teamMembersProvider = Provider<List<TeamMember>>((ref) {
  final isDemo = ref.watch(isDemoSessionProvider);
  final members = ref.watch(authRepositoryProvider).getTeamMembers();
  if (isDemo && members.isEmpty) {
    return const MockAuthRepository().getTeamMembers();
  }
  return members;
});

class NotificationsNotifier extends Notifier<List<NotificationItem>> {
  @override
  List<NotificationItem> build() {
    final isDemo = ref.watch(isDemoSessionProvider);
    if (!isDemo) {
      unawaited(_hydrateFromSupabase());
      return const <NotificationItem>[];
    }
    return List<NotificationItem>.from(
      ref.watch(notificationRepositoryProvider).getNotifications(),
    );
  }

  Future<void> _hydrateFromSupabase() async {
    try {
      final user = ref.read(authUserProvider).valueOrNull;
      if (user == null) return;
      final remote = await ref
          .read(supabaseNotificationRepositoryProvider)
          .fetchNotifications(user.id);
      state = remote;
    } catch (_) {
      // Keep current state if offline or unavailable.
    }
  }

  Future<void> markRead(String notificationId) async {
    state = [
      for (final item in state)
        if (item.id == notificationId) item.copyWith(isRead: true) else item,
    ];
    if (!ref.read(isDemoSessionProvider)) {
      await ref
          .read(supabaseNotificationRepositoryProvider)
          .markRead(notificationId);
    }
  }

  Future<void> markAllRead() async {
    state = [
      for (final item in state)
        if (!item.isRead) item.copyWith(isRead: true) else item,
    ];
    if (!ref.read(isDemoSessionProvider)) {
      final user = ref.read(authUserProvider).valueOrNull;
      if (user != null) {
        await ref
            .read(supabaseNotificationRepositoryProvider)
            .markAllRead(user.id);
      }
    }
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
