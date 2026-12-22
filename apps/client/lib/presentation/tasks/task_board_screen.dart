import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:hackmate/domain/services/dependency_graph.dart';
import 'package:hackmate/presentation/tasks/task_detail_screen.dart';

enum _TaskFilter {
  all('All', devOnly: false),
  myTasks('My To-Dos', devOnly: false),
  todo('To do', devOnly: false),
  doing('Doing', devOnly: false),
  done('Done', devOnly: false),
  needsMyReview('Needs my review', devOnly: true),
  waitingOnOthers('Waiting on others', devOnly: true),
  overdue('Overdue', devOnly: true);

  const _TaskFilter(this.label, {required this.devOnly});
  final String label;
  final bool devOnly;
}

/// Task board with filter chips, mobile list navigation, and Windows desktop
/// split-pane inspector.
class TaskBoardScreen extends ConsumerStatefulWidget {
  const TaskBoardScreen({super.key});

  @override
  ConsumerState<TaskBoardScreen> createState() => _TaskBoardScreenState();
}

class _TaskBoardScreenState extends ConsumerState<TaskBoardScreen> {
  _TaskFilter _selectedFilter = _TaskFilter.all;

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(tasksProvider);
    final currentUser = ref.watch(authUserProvider).valueOrNull;
    final developerMode = ref.watch(developerModeProvider);
    final members = ref.watch(teamMembersProvider);
    final selectedTaskId = ref.watch(selectedTaskIdProvider);
    final isDesktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.desktop;
    final colors = context.colors;

    final availableFilters = _TaskFilter.values
        .where((f) => developerMode || !f.devOnly)
        .toList();
    final activeFilter = availableFilters.contains(_selectedFilter)
        ? _selectedFilter
        : _TaskFilter.all;

    final byId = <String, HackTask>{
      for (final task in tasks) task.id: task,
    };
    final memberNames = <String, String>{
      for (final member in members) member.id: member.displayName,
    };

    final now = DateTime.now().toUtc();
    final filteredTasks = tasks
        .where(
          (task) => _matchesFilter(
            task: task,
            filter: activeFilter,
            currentUserId: currentUser?.id,
            byId: byId,
            now: now,
          ),
        )
        .toList();

    final String? effectiveSelectedId = filteredTasks.isEmpty
        ? null
        : (selectedTaskId != null &&
                filteredTasks.any((t) => t.id == selectedTaskId))
            ? selectedTaskId
            : filteredTasks.first.id;

    final Widget listPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: availableFilters.map((filter) {
                final isSelected = filter == activeFilter;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: FilterChip(
                    label: Text(filter.label),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() => _selectedFilter = filter);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: filteredTasks.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: EmptyState(
                    icon: Icons.check_box_outlined,
                    title: 'No matching tasks',
                    message:
                        'Try switching filters to view tasks in another state.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: filteredTasks.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final task = filteredTasks[index];
                    final blocking = DependencyGraph.blockingPrerequisites(
                      task: task,
                      byId: byId,
                    );
                    final isSelected =
                        isDesktop && task.id == effectiveSelectedId;

                    return _TaskRowCard(
                      task: task,
                      memberNames: memberNames,
                      blockingCount: developerMode ? blocking.length : 0,
                      developerMode: developerMode,
                      isSelected: isSelected,
                      onTap: () {
                        if (isDesktop) {
                          ref
                              .read(selectedTaskIdProvider.notifier)
                              .select(task.id);
                        } else {
                          context.push('/tasks/${task.id}');
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );

    if (!isDesktop) {
      return listPane;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          width: 420,
          child: listPane,
        ),
        VerticalDivider(
          width: 1,
          thickness: 1,
          color: colors.outlineVariant,
        ),
        Expanded(
          child: effectiveSelectedId == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: EmptyState(
                      icon: Icons.view_sidebar_outlined,
                      title: 'Select a task',
                      message:
                          'Choose a task from the list to inspect checklists, '
                          'dependencies, Git evidence, and review actions.',
                    ),
                  ),
                )
              : TaskDetailPane(taskId: effectiveSelectedId),
        ),
      ],
    );
  }
  bool _matchesFilter({
    required HackTask task,
    required _TaskFilter filter,
    required String? currentUserId,
    required Map<String, HackTask> byId,
    required DateTime now,
  }) {
    switch (filter) {
      case _TaskFilter.all:
        return true;
      case _TaskFilter.myTasks:
        return currentUserId != null &&
            task.assigneeIds.contains(currentUserId);
      case _TaskFilter.todo:
        return task.status == TaskStatus.backlog ||
            task.status == TaskStatus.ready ||
            task.status == TaskStatus.blocked;
      case _TaskFilter.doing:
        return task.status == TaskStatus.inProgress ||
            task.status == TaskStatus.readyForReview ||
            task.status == TaskStatus.changesRequested;
      case _TaskFilter.done:
        return task.status == TaskStatus.approved ||
            task.status == TaskStatus.done;
      case _TaskFilter.needsMyReview:
        return currentUserId != null &&
            task.reviewerId == currentUserId &&
            task.status == TaskStatus.readyForReview;
      case _TaskFilter.waitingOnOthers:
        final blocking = DependencyGraph.blockingPrerequisites(
          task: task,
          byId: byId,
        );
        return blocking.isNotEmpty ||
            task.status == TaskStatus.blocked ||
            task.status == TaskStatus.readyForReview;
      case _TaskFilter.overdue:
        return task.dueAt != null &&
            task.dueAt!.isBefore(now) &&
            task.status != TaskStatus.approved &&
            task.status != TaskStatus.done;
    }
  }
}

class _TaskRowCard extends StatelessWidget {
  const _TaskRowCard({
    required this.task,
    required this.memberNames,
    required this.blockingCount,
    required this.developerMode,
    required this.isSelected,
    required this.onTap,
  });

  final HackTask task;
  final Map<String, String> memberNames;
  final int blockingCount;
  final bool developerMode;
  final bool isSelected;
  final VoidCallback onTap;

  ({String label, StatusTone tone, IconData icon}) _simpleBadge(
    TaskStatus status,
  ) {
    if (status == TaskStatus.approved || status == TaskStatus.done) {
      return (
        label: 'Done',
        tone: StatusTone.success,
        icon: Icons.check_circle_outline,
      );
    }
    if (status == TaskStatus.inProgress ||
        status == TaskStatus.readyForReview ||
        status == TaskStatus.changesRequested) {
      return (
        label: 'Doing',
        tone: StatusTone.info,
        icon: Icons.play_circle_outline,
      );
    }
    return (
      label: 'To do',
      tone: StatusTone.neutral,
      icon: Icons.radio_button_unchecked,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final statusBadge = developerMode
        ? taskStatusBadgeInfo(task.status)
        : _simpleBadge(task.status);
    final priorityBadge = taskPriorityBadgeInfo(task.priority);

    final assigneesLabel = task.assigneeIds.isEmpty
        ? 'Unassigned'
        : task.assigneeIds.map((id) => memberNames[id] ?? id).join(', ');
    final reviewerLabel = task.reviewerId == null
        ? 'No reviewer'
        : (memberNames[task.reviewerId!] ?? task.reviewerId!);

    return HackMateCard(
      borderColor: isSelected ? colors.primary : null,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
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
              if (developerMode && blockingCount > 0)
                StatusBadge(
                  label: 'Locked ($blockingCount)',
                  tone: StatusTone.blocked,
                  icon: Icons.lock_outline,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            task.title,
            style: textTheme.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            developerMode
                ? 'Assignee: $assigneesLabel · Reviewer: $reviewerLabel'
                : 'Assigned to: $assigneesLabel',
            style: textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
