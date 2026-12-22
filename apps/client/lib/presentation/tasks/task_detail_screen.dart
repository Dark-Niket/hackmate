import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:hackmate/domain/services/dependency_graph.dart';
import 'package:hackmate/domain/services/state_machine.dart';
import 'package:intl/intl.dart';

/// Full-page task detail screen for mobile and direct deep-link routes.
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({
    super.key,
    required this.taskId,
  });

  final String taskId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task detail'),
      ),
      body: SafeArea(
        child: TaskDetailPane(taskId: taskId),
      ),
    );
  }
}

/// Reusable task detail and review/handoff inspector used both inside
/// [TaskDetailScreen] and the desktop split-pane [TaskBoardScreen].
class TaskDetailPane extends ConsumerWidget {
  const TaskDetailPane({
    super.key,
    required this.taskId,
  });

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider);
    final members = ref.watch(teamMembersProvider);
    final currentUser = ref.watch(authUserProvider).valueOrNull;
    final developerMode = ref.watch(developerModeProvider);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final byId = <String, HackTask>{
      for (final t in tasks) t.id: t,
    };
    final task = byId[taskId];

    if (task == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: EmptyState(
            icon: Icons.search_off,
            title: 'Task not found',
            message: 'This task may have been removed or is unavailable.',
          ),
        ),
      );
    }

    final memberNames = <String, String>{
      for (final m in members) m.id: m.displayName,
    };

    final blockingPrereqs = DependencyGraph.blockingPrerequisites(
      task: task,
      byId: byId,
    );
    final isLocked = blockingPrereqs.isNotEmpty;
    final canSubmit = TaskStateMachine.canSubmitForReview(task) && !isLocked;

    final assigneesLabel = task.assigneeIds.isEmpty
        ? 'Unassigned'
        : task.assigneeIds.map((id) => memberNames[id] ?? id).join(', ');
    final reviewerLabel = task.reviewerId == null
        ? 'No reviewer assigned'
        : (memberNames[task.reviewerId!] ?? task.reviewerId!);
    final recipientLabel = task.downstreamRecipientId == null
        ? 'None specified'
        : (memberNames[task.downstreamRecipientId!] ??
            task.downstreamRecipientId!);

    final canReview = currentUser != null &&
        (task.reviewerId == null || task.reviewerId == currentUser.id) &&
        task.status == TaskStatus.readyForReview;

    final canAcknowledge = currentUser != null &&
        (task.status == TaskStatus.approved ||
            task.status == TaskStatus.done) &&
        (task.downstreamRecipientId == null ||
            task.downstreamRecipientId == currentUser.id);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _HeaderSection(
            task: task,
            isLocked: developerMode && isLocked,
            colors: colors,
            textTheme: textTheme,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (!developerMode) ...<Widget>[
            _SimpleStatusCard(
              task: task,
              onSelectStatus: (status) => ref
                  .read(tasksProvider.notifier)
                  .setSimpleStatus(task.id, status),
              textTheme: textTheme,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          _OwnershipSection(
            assigneesLabel: assigneesLabel,
            reviewerLabel: reviewerLabel,
            recipientLabel: recipientLabel,
            dueAt: task.dueAt,
            timezone: task.timezone,
            showWorkflowRoles: developerMode,
            colors: colors,
            textTheme: textTheme,
          ),
          const SizedBox(height: AppSpacing.lg),
          _ChecklistSection(
            task: task,
            onToggle: (itemId) => ref
                .read(tasksProvider.notifier)
                .toggleChecklistItem(task.id, itemId),
            colors: colors,
            textTheme: textTheme,
          ),
          if (developerMode) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            _WorkflowActionsSection(
              task: task,
              isLocked: isLocked,
              canSubmit: canSubmit,
              canReview: canReview,
              canAcknowledge: canAcknowledge,
              memberNames: memberNames,
              onSubmitForReview: () => _showSubmitForReviewDialog(
                context: context,
                ref: ref,
                task: task,
              ),
              onReviewDecision: (decision) => _showReviewDialog(
                context: context,
                ref: ref,
                task: task,
                decision: decision,
              ),
              onAcknowledgeHandoff: () => _showAcknowledgeHandoffDialog(
                context: context,
                ref: ref,
                task: task,
              ),
              colors: colors,
              textTheme: textTheme,
            ),
            const SizedBox(height: AppSpacing.lg),
            HackMateCard(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                title: Text(
                  'Technical & Git details (optional)',
                  style: textTheme.titleSmall,
                ),
                subtitle: Text(
                  'Waiting-on tasks, branch, and pull request links',
                  style: textTheme.bodySmall,
                ),
                childrenPadding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                children: <Widget>[
                  _DependenciesSection(
                    task: task,
                    allTasks: tasks,
                    byId: byId,
                    blockingPrereqs: blockingPrereqs,
                    onAddDependency: () => _showAddDependencyDialog(
                      context: context,
                      ref: ref,
                      task: task,
                      allTasks: tasks,
                    ),
                    colors: colors,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _GitEvidenceSection(
                    task: task,
                    colors: colors,
                    textTheme: textTheme,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showAddDependencyDialog({
    required BuildContext context,
    required WidgetRef ref,
    required HackTask task,
    required List<HackTask> allTasks,
  }) async {
    final candidates = allTasks
        .where(
          (candidate) =>
              candidate.id != task.id &&
              !task.dependsOnTaskIds.contains(candidate.id),
        )
        .toList();

    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No other tasks available to link as a prerequisite.'),
        ),
      );
      return;
    }

    String selectedId = candidates.first.id;
    String? cycleError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final wouldCycle = DependencyGraph.wouldCreateCycle(
              tasks: allTasks,
              taskId: task.id,
              dependsOnTaskId: selectedId,
            );

            return AlertDialog(
              title: const Text('Add dependency prerequisite'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Select an upstream task that must reach Approved or Done '
                      'before "${task.title}" unlocks.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      value: selectedId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Prerequisite task',
                      ),
                      items: candidates
                          .map(
                            (candidate) => DropdownMenuItem<String>(
                              value: candidate.id,
                              child: Text(
                                candidate.title,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setDialogState(() {
                          selectedId = value;
                          cycleError = DependencyGraph.wouldCreateCycle(
                            tasks: allTasks,
                            taskId: task.id,
                            dependsOnTaskId: value,
                          )
                              ? 'Cannot add dependency: this would create a cycle.'
                              : null;
                        });
                      },
                    ),
                    if (wouldCycle || cycleError != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.md),
                      ErrorBanner(
                        message: cycleError ??
                            'Cannot add dependency: this would create a cycle.',
                      ),
                    ],
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: wouldCycle
                      ? null
                      : () {
                          try {
                            ref.read(tasksProvider.notifier).addDependency(
                                  taskId: task.id,
                                  dependsOnTaskId: selectedId,
                                );
                            Navigator.of(dialogContext).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Dependency prerequisite added.'),
                              ),
                            );
                          } on ArgumentError catch (error) {
                            setDialogState(() {
                              cycleError = error.message.toString();
                            });
                          }
                        },
                  child: const Text('Add dependency'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showSubmitForReviewDialog({
    required BuildContext context,
    required WidgetRef ref,
    required HackTask task,
  }) async {
    final notesController =
        TextEditingController(text: task.handoffNotes ?? '');
    final branchController =
        TextEditingController(text: task.linkedBranch ?? '');
    final prController = TextEditingController(text: task.pullRequestUrl ?? '');

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Submit for human review'),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Handoff notes',
                      hintText: 'Summarize what was verified and what to check',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: branchController,
                    decoration: const InputDecoration(
                      labelText: 'Linked branch (optional)',
                      hintText: 'feature/auth-api',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: prController,
                    decoration: const InputDecoration(
                      labelText: 'Pull request URL (optional)',
                      hintText: 'https://github.com/org/repo/pull/12',
                    ),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final navigator = Navigator.of(dialogContext);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    final branch = branchController.text.trim();
                    final pr = prController.text.trim();
                    final notes = notesController.text.trim();
                    await ref.read(tasksProvider.notifier).submitForReview(
                          taskId: task.id,
                          handoffNotes: notes.isEmpty ? null : notes,
                          linkedBranch: branch.isEmpty ? null : branch,
                          pullRequestUrl: pr.isEmpty ? null : pr,
                        );
                    navigator.pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Task submitted for human review.'),
                      ),
                    );
                  } on StateError catch (error) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(error.message)),
                    );
                  }
                },
                child: const Text('Submit for review'),
              ),
            ],
          );
        },
      );
    } finally {
      notesController.dispose();
      branchController.dispose();
      prController.dispose();
    }
  }

  Future<void> _showReviewDialog({
    required BuildContext context,
    required WidgetRef ref,
    required HackTask task,
    required ReviewDecision decision,
  }) async {
    final commentController = TextEditingController();
    final title = switch (decision) {
      ReviewDecision.approved => 'Approve task',
      ReviewDecision.changesRequested => 'Request changes',
      ReviewDecision.blocked => 'Block task',
    };

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: 420,
              child: TextField(
                controller: commentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Review comment',
                  hintText:
                      'Record your verification notes or requested changes',
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final navigator = Navigator.of(dialogContext);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await ref.read(tasksProvider.notifier).reviewTask(
                          taskId: task.id,
                          decision: decision,
                          comment: commentController.text.trim().isEmpty
                              ? title
                              : commentController.text.trim(),
                        );
                    navigator.pop();
                    messenger.showSnackBar(
                      SnackBar(content: Text('Review recorded: $title.')),
                    );
                  } on StateError catch (error) {
                    navigator.pop();
                    messenger.showSnackBar(
                      SnackBar(content: Text(error.message)),
                    );
                  }
                },
                child: Text(title),
              ),
            ],
          );
        },
      );
    } finally {
      commentController.dispose();
    }
  }

  Future<void> _showAcknowledgeHandoffDialog({
    required BuildContext context,
    required WidgetRef ref,
    required HackTask task,
  }) async {
    final noteController = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Acknowledge handoff'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Acknowledging a handoff confirms you have received the '
                    'approved deliverable and are taking the next step. This is '
                    'separate from reviewer approval.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Handoff acknowledgement note (optional)',
                      hintText: 'Received API details; starting integration.',
                    ),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final navigator = Navigator.of(dialogContext);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    final note = noteController.text.trim();
                    await ref.read(tasksProvider.notifier).acknowledgeHandoff(
                          taskId: task.id,
                          status: HandoffAckStatus.acknowledged,
                          note: note.isEmpty ? null : note,
                        );
                    navigator.pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Handoff acknowledged.'),
                      ),
                    );
                  } on StateError catch (error) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(error.message)),
                    );
                  }
                },
                child: const Text('Acknowledge handoff'),
              ),
            ],
          );
        },
      );
    } finally {
      noteController.dispose();
    }
  }
}

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({
    required this.task,
    required this.isLocked,
    required this.colors,
    required this.textTheme,
  });

  final HackTask task;
  final bool isLocked;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final statusBadge = taskStatusBadgeInfo(task.status);
    final priorityBadge = taskPriorityBadgeInfo(task.priority);

    return HackMateCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              StatusBadge(
                label: statusBadge.label,
                tone: statusBadge.tone,
                icon: statusBadge.icon,
              ),
              StatusBadge(
                label: priorityBadge.label,
                tone: priorityBadge.tone,
                icon: priorityBadge.icon,
              ),
              if (isLocked)
                const StatusBadge(
                  label: 'Locked by dependencies',
                  tone: StatusTone.blocked,
                  icon: Icons.lock_outline,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(task.title, style: textTheme.headlineMedium),
          if (task.description != null &&
              task.description!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(task.description!, style: textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class _SimpleStatusCard extends StatelessWidget {
  const _SimpleStatusCard({
    required this.task,
    required this.onSelectStatus,
    required this.textTheme,
  });

  final HackTask task;
  final ValueChanged<TaskStatus> onSelectStatus;
  final TextTheme textTheme;

  TaskStatus get _bucket {
    switch (task.status) {
      case TaskStatus.approved:
      case TaskStatus.done:
        return TaskStatus.done;
      case TaskStatus.inProgress:
      case TaskStatus.readyForReview:
      case TaskStatus.changesRequested:
        return TaskStatus.inProgress;
      case TaskStatus.backlog:
      case TaskStatus.ready:
      case TaskStatus.blocked:
        return TaskStatus.ready;
    }
  }

  @override
  Widget build(BuildContext context) {
    return HackMateCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Progress', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<TaskStatus>(
            segments: const <ButtonSegment<TaskStatus>>[
              ButtonSegment<TaskStatus>(
                value: TaskStatus.ready,
                label: Text('To do'),
              ),
              ButtonSegment<TaskStatus>(
                value: TaskStatus.inProgress,
                label: Text('Doing'),
              ),
              ButtonSegment<TaskStatus>(
                value: TaskStatus.done,
                label: Text('Done'),
              ),
            ],
            selected: <TaskStatus>{_bucket},
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) {
                onSelectStatus(selection.first);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _OwnershipSection extends StatelessWidget {
  const _OwnershipSection({
    required this.assigneesLabel,
    required this.reviewerLabel,
    required this.recipientLabel,
    required this.dueAt,
    required this.timezone,
    required this.showWorkflowRoles,
    required this.colors,
    required this.textTheme,
  });

  final String assigneesLabel;
  final String reviewerLabel;
  final String recipientLabel;
  final DateTime? dueAt;
  final String timezone;
  final bool showWorkflowRoles;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final dueLabel = dueAt == null
        ? 'No due date'
        : '${DateFormat('MMM d, HH:mm').format(dueAt!.toLocal())} ($timezone)';

    return HackMateCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Who is doing what', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          _InfoRow(
            icon: Icons.person_outline,
            label: 'Assigned to',
            value: assigneesLabel,
            colors: colors,
            textTheme: textTheme,
          ),
          if (showWorkflowRoles) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            _InfoRow(
              icon: Icons.verified_user_outlined,
              label: 'Checked by',
              value: reviewerLabel,
              colors: colors,
              textTheme: textTheme,
            ),
            const SizedBox(height: AppSpacing.sm),
            _InfoRow(
              icon: Icons.swap_horiz,
              label: 'Next person in line',
              value: recipientLabel,
              colors: colors,
              textTheme: textTheme,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(
            icon: Icons.schedule,
            label: 'Due',
            value: dueLabel,
            monoValue: dueAt != null,
            colors: colors,
            textTheme: textTheme,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.colors,
    required this.textTheme,
    this.monoValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final AppColorTokens colors;
  final TextTheme textTheme;
  final bool monoValue;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 16, color: colors.onSurfaceVariant),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 148,
          child: Text(label, style: textTheme.bodySmall),
        ),
        Expanded(
          child: Text(
            value,
            style: monoValue
                ? AppTypography.monoSm(colors.onSurface)
                : textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

class _ChecklistSection extends StatelessWidget {
  const _ChecklistSection({
    required this.task,
    required this.onToggle,
    required this.colors,
    required this.textTheme,
  });

  final HackTask task;
  final ValueChanged<String> onToggle;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final completedCount =
        task.checklist.where((item) => item.isCompleted).length;

    return HackMateCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Acceptance criteria',
                  style: textTheme.titleMedium,
                ),
              ),
              Text(
                '$completedCount/${task.checklist.length} done',
                style: AppTypography.monoSm(colors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (task.checklist.isEmpty)
            Text(
              'No acceptance checklist items defined.',
              style: textTheme.bodySmall,
            )
          else
            ...task.checklist.map(
              (item) => CheckboxListTile(
                value: item.isCompleted,
                onChanged: (_) => onToggle(item.id),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  item.title,
                  style: textTheme.bodyMedium?.copyWith(
                    decoration:
                        item.isCompleted ? TextDecoration.lineThrough : null,
                    color: item.isCompleted
                        ? colors.onSurfaceVariant
                        : colors.onSurface,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DependenciesSection extends StatelessWidget {
  const _DependenciesSection({
    required this.task,
    required this.allTasks,
    required this.byId,
    required this.blockingPrereqs,
    required this.onAddDependency,
    required this.colors,
    required this.textTheme,
  });

  final HackTask task;
  final List<HackTask> allTasks;
  final Map<String, HackTask> byId;
  final List<HackTask> blockingPrereqs;
  final VoidCallback onAddDependency;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final prerequisites = task.dependsOnTaskIds
        .map((id) => byId[id])
        .whereType<HackTask>()
        .toList();

    return HackMateCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Dependency prerequisites',
                  style: textTheme.titleMedium,
                ),
              ),
              OutlinedButton.icon(
                onPressed: onAddDependency,
                icon: const Icon(Icons.add_link, size: 16),
                label: const Text('Add dependency'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (blockingPrereqs.isNotEmpty) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.blockedContainer,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.lock_outline,
                    size: 18,
                    color: colors.onBlockedContainer,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Locked until ${blockingPrereqs.length} prerequisite '
                      '${blockingPrereqs.length == 1 ? 'task reaches' : 'tasks reach'} '
                      'Approved or Done: '
                      '${blockingPrereqs.map((t) => t.title).join(', ')}.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onBlockedContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (prerequisites.isEmpty)
            Text(
              'No upstream prerequisites. This task is independent.',
              style: textTheme.bodySmall,
            )
          else
            ...prerequisites.map((prereq) {
              final isSatisfied = prereq.status == TaskStatus.approved ||
                  prereq.status == TaskStatus.done;
              final badge = taskStatusBadgeInfo(prereq.status);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: <Widget>[
                    Icon(
                      isSatisfied
                          ? Icons.check_circle_outline
                          : Icons.lock_clock,
                      size: 16,
                      color: isSatisfied ? colors.success : colors.blocked,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(prereq.title, style: textTheme.bodyMedium),
                    ),
                    StatusBadge(
                      label: badge.label,
                      tone: badge.tone,
                      icon: badge.icon,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _GitEvidenceSection extends StatelessWidget {
  const _GitEvidenceSection({
    required this.task,
    required this.colors,
    required this.textTheme,
  });

  final HackTask task;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return HackMateCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Git evidence', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.infoContainer,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: colors.onInfoContainer,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Git activity is evidence only — human review is required for approval.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onInfoContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _InfoRow(
            icon: Icons.call_split,
            label: 'Linked branch',
            value: task.linkedBranch ?? 'Not linked',
            monoValue: task.linkedBranch != null,
            colors: colors,
            textTheme: textTheme,
          ),
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(
            icon: Icons.merge_type,
            label: 'Pull request URL',
            value: task.pullRequestUrl ?? 'Not linked',
            monoValue: task.pullRequestUrl != null,
            colors: colors,
            textTheme: textTheme,
          ),
        ],
      ),
    );
  }
}

class _WorkflowActionsSection extends StatelessWidget {
  const _WorkflowActionsSection({
    required this.task,
    required this.isLocked,
    required this.canSubmit,
    required this.canReview,
    required this.canAcknowledge,
    required this.memberNames,
    required this.onSubmitForReview,
    required this.onReviewDecision,
    required this.onAcknowledgeHandoff,
    required this.colors,
    required this.textTheme,
  });

  final HackTask task;
  final bool isLocked;
  final bool canSubmit;
  final bool canReview;
  final bool canAcknowledge;
  final Map<String, String> memberNames;
  final VoidCallback onSubmitForReview;
  final ValueChanged<ReviewDecision> onReviewDecision;
  final VoidCallback onAcknowledgeHandoff;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return HackMateCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Actions & handoff', style: textTheme.titleMedium),
          if (task.handoffNotes != null &&
              task.handoffNotes!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Notes for next person: ${task.handoffNotes!}',
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              FilledButton.icon(
                onPressed: canSubmit ? onSubmitForReview : null,
                icon: const Icon(Icons.send_outlined, size: 16),
                label: const Text('Submit for review'),
              ),
              if (canReview) ...<Widget>[
                FilledButton.icon(
                  onPressed: () => onReviewDecision(ReviewDecision.approved),
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Approve'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      onReviewDecision(ReviewDecision.changesRequested),
                  icon: const Icon(Icons.edit_note, size: 16),
                  label: const Text('Request changes'),
                ),
                OutlinedButton.icon(
                  onPressed: () => onReviewDecision(ReviewDecision.blocked),
                  icon: const Icon(Icons.block, size: 16),
                  label: const Text('Block'),
                ),
              ],
              if (canAcknowledge)
                OutlinedButton.icon(
                  onPressed: onAcknowledgeHandoff,
                  icon: const Icon(Icons.handshake_outlined, size: 16),
                  label: const Text("Got it, I'm on it"),
                ),
            ],
          ),
          if (!canSubmit &&
              task.status != TaskStatus.approved &&
              task.status != TaskStatus.done) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              isLocked
                  ? 'Complete all prerequisite dependencies before submitting.'
                  : 'Complete all acceptance checklist items before submitting for review.',
              style: textTheme.bodySmall,
            ),
          ],
          if (task.handoffAck != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                const StatusBadge(
                  label: 'Handoff acknowledged',
                  tone: StatusTone.success,
                  icon: Icons.handshake_outlined,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'By ${memberNames[task.handoffAck!.recipientId] ?? task.handoffAck!.recipientId}'
                    '${task.handoffAck!.note != null ? ' — "${task.handoffAck!.note}"' : ''}',
                    style: textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          if (task.reviews.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Text('Review history', style: textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            ...task.reviews.map((review) {
              final reviewerName =
                  memberNames[review.reviewerId] ?? review.reviewerId;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  '${review.decision.name} by $reviewerName: ${review.comment}',
                  style: textTheme.bodySmall,
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

/// Visual badge metadata for [TaskStatus].
({String label, StatusTone tone, IconData icon}) taskStatusBadgeInfo(
  TaskStatus status,
) {
  return switch (status) {
    TaskStatus.backlog => (
        label: 'Backlog',
        tone: StatusTone.neutral,
        icon: Icons.inbox_outlined,
      ),
    TaskStatus.ready => (
        label: 'Ready',
        tone: StatusTone.info,
        icon: Icons.play_circle_outline,
      ),
    TaskStatus.inProgress => (
        label: 'In progress',
        tone: StatusTone.primary,
        icon: Icons.timelapse,
      ),
    TaskStatus.blocked => (
        label: 'Blocked',
        tone: StatusTone.blocked,
        icon: Icons.lock_outline,
      ),
    TaskStatus.readyForReview => (
        label: 'Ready for review',
        tone: StatusTone.warning,
        icon: Icons.rate_review_outlined,
      ),
    TaskStatus.changesRequested => (
        label: 'Changes requested',
        tone: StatusTone.danger,
        icon: Icons.edit_note,
      ),
    TaskStatus.approved => (
        label: 'Approved',
        tone: StatusTone.success,
        icon: Icons.check_circle_outline,
      ),
    TaskStatus.done => (
        label: 'Done',
        tone: StatusTone.success,
        icon: Icons.task_alt,
      ),
  };
}

/// Visual badge metadata for [TaskPriority].
({String label, StatusTone tone, IconData icon}) taskPriorityBadgeInfo(
  TaskPriority priority,
) {
  return switch (priority) {
    TaskPriority.low => (
        label: 'Low',
        tone: StatusTone.neutral,
        icon: Icons.arrow_downward,
      ),
    TaskPriority.normal => (
        label: 'Normal',
        tone: StatusTone.info,
        icon: Icons.remove,
      ),
    TaskPriority.high => (
        label: 'High',
        tone: StatusTone.warning,
        icon: Icons.arrow_upward,
      ),
    TaskPriority.urgent => (
        label: 'Urgent',
        tone: StatusTone.danger,
        icon: Icons.priority_high,
      ),
  };
}
