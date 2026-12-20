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
  all('All'),
  myTasks('My tasks'),
  needsMyReview('Needs my review'),
  waitingOnOthers('Waiting on others'),
  overdue('Overdue');

  const _TaskFilter(this.label);
  final String label;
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
    final members = ref.watch(teamMembersProvider);
    final selectedTaskId = ref.watch(selectedTaskIdProvider);
    final isDesktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.desktop;
    final colors = context.colors;

    final byId = <String, HackTask>{
      for (final task in tasks) task.id: task,
    };
    final memberNames = <String, String>{
      for (final member in members) member.id: member.displayName,
    };

    final now = DateTime.now().toUtc();
    final filteredTasks = tasks.where((task) {
      final blocking = DependencyGraph.blockingPrerequisites(
        task: task,
        byId: byId,
      );
      return switch (_selectedFilter) {
        _TaskFilter.all => true,
        _TaskFilter.myTasks =>
          currentUser != null && task.assigneeIds.contains(currentUser.id),
        _TaskFilter.needsMyReview => currentUser != null &&
            task.reviewerId == currentUser.id &&
            task.status == TaskStatus.readyForReview,
        _TaskFilter.waitingOnOthers => blocking.isNotEmpty ||
            task.status == TaskStatus.blocked ||
            task.status == TaskStatus.readyForReview,
        _TaskFilter.overdue => task.dueAt != null &&
            task.dueAt!.isBefore(now) &&
            task.status != TaskStatus.approved &&
            task.status != TaskStatus.done,
      };
    }).toList();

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
              children: _TaskFilter.values.map((filter) {
                final isSelected = filter == _selectedFilter;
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
                      blockingCount: blocking.length,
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
}

class _TaskRowCard extends StatelessWidget {
  const _TaskRowCard({
    required this.task,
    required this.memberNames,
    required this.blockingCount,
    required this.isSelected,
    required this.onTap,
  });

  final HackTask task;
  final Map<String, String> memberNames;
  final int blockingCount;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final statusBadge = taskStatusBadgeInfo(task.status);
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
              if (blockingCount > 0)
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
            'Assignee: $assigneesLabel · Reviewer: $reviewerLabel',
            style: textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
