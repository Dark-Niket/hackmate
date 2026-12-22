import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/domain/models/models.dart';

/// Primary operational dashboard prioritizing the next critical milestone,
/// tasks needing human action, and active hackathons.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= AppBreakpoints.desktop;

    final user = ref.watch(authUserProvider).valueOrNull;
    final developerMode = ref.watch(developerModeProvider);
    final hackathons = ref.watch(hackathonsProvider);
    final isDemo = hackathons.any((h) => h.isDemo);
    final milestones = ref.watch(milestonesProvider);
    final tasks = ref.watch(tasksProvider);

    final upcomingMilestones = milestones
        .where(
          (m) =>
              m.status != MilestoneStatus.submitted &&
              m.status != MilestoneStatus.confirmed,
        )
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

    final nextMilestone =
        upcomingMilestones.isNotEmpty ? upcomingMilestones.first : null;
    final nextHackathon = nextMilestone == null
        ? null
        : hackathons
            .where((h) => h.id == nextMilestone.hackathonId)
            .firstOrNull;

    final reviewTasks =
        tasks.where((t) => t.status == TaskStatus.readyForReview).toList();
    final blockedTasks =
        tasks.where((t) => t.status == TaskStatus.blocked).toList();
    final pendingHandoffTasks = tasks
        .where(
          (t) =>
              t.status == TaskStatus.approved &&
              (t.handoffAck == null ||
                  t.handoffAck!.status == HandoffAckStatus.pending) &&
              (user == null || t.downstreamRecipientId == user.id),
        )
        .toList();

    final activeHackathons = hackathons
        .where(
          (h) =>
              h.participationStatus == ParticipationStatus.active ||
              h.participationStatus == ParticipationStatus.registered,
        )
        .toList();

    final myActiveTasks = tasks
        .where(
          (t) =>
              t.status != TaskStatus.done &&
              t.status != TaskStatus.approved &&
              (user == null || t.assigneeIds.contains(user.id)),
        )
        .toList();

    final Widget actionSection = developerMode
        ? _NeedsMyActionSection(
            reviewTasks: reviewTasks,
            blockedTasks: blockedTasks,
            pendingHandoffTasks: pendingHandoffTasks,
          )
        : _MyTodosSection(tasks: myActiveTasks);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Greeting + Demo data label + Quick actions
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Welcome back, ${user?.displayName ?? 'Builder'}',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (isDemo) ...[
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                              child: Text(
                                'Demo data',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSecondaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        developerMode
                            ? 'Your upcoming deadlines, tasks to check, and '
                                'team handoffs.'
                            : 'Your next deadline and what your team is '
                                'working on.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => context.go('/tasks'),
                        icon: const Icon(Icons.check_box_outlined, size: 18),
                        label: Text(developerMode ? 'View tasks' : 'To-Dos'),
                      ),
                      FilledButton.icon(
                        onPressed: () => context.go('/hackathons/new'),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add hackathon'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 2. "Next up" critical milestone card
              _NextUpMilestoneCard(
                milestone: nextMilestone,
                hackathon: nextHackathon,
              ),
              const SizedBox(height: 24),

              // 3. Needs my action + Active hackathons
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: actionSection,
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 5,
                      child: _ActiveHackathonsSection(
                        hackathons: activeHackathons,
                        milestones: milestones,
                      ),
                    ),
                  ],
                )
              else ...[
                actionSection,
                const SizedBox(height: 24),
                _ActiveHackathonsSection(
                  hackathons: activeHackathons,
                  milestones: milestones,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NextUpMilestoneCard extends StatelessWidget {
  const _NextUpMilestoneCard({
    required this.milestone,
    required this.hackathon,
  });

  final Milestone? milestone;
  final Hackathon? hackathon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (milestone == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(
              Icons.event_available_outlined,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'No pending milestone deadlines. Add a hackathon or milestone to track your next cutoff.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final m = milestone!;
    final due = m.dueAt;
    final remaining = due.difference(DateTime.now().toUtc());
    final isOverdue = remaining.isNegative;
    final countdownText = _formatCountdown(remaining);
    final deadlineText = '${_formatUtcIsoShort(due)} (${m.timezone})';

    return Material(
      color: colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => context.go(
          '/hackathons/${m.hackathonId}/milestones/${m.id}',
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isOverdue ? colorScheme.error : colorScheme.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'NEXT UP',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color:
                          isOverdue ? colorScheme.error : colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  if (hackathon != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '· ${hackathon!.name}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const Spacer(),
                  _MilestoneStatusChip(status: m.status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 15,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              deadlineText,
                              style: AppTypography.monoMd(
                                colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isOverdue
                          ? colorScheme.errorContainer
                          : colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      countdownText,
                      style: AppTypography.monoMd(
                        isOverdue
                            ? colorScheme.onErrorContainer
                            : colorScheme.onPrimaryContainer,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyTodosSection extends StatelessWidget {
  const _MyTodosSection({required this.tasks});

  final List<HackTask> tasks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'My To-Dos',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${tasks.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'All caught up! Nothing on your list right now.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final task in tasks.take(6))
              _ActionRow(
                icon: task.status == TaskStatus.inProgress
                    ? Icons.play_circle_outline
                    : Icons.radio_button_unchecked,
                badgeLabel:
                    task.status == TaskStatus.inProgress ? 'Doing' : 'To do',
                badgeColor: task.status == TaskStatus.inProgress
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerHigh,
                badgeTextColor: task.status == TaskStatus.inProgress
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurface,
                title: task.title,
                subtitle: task.description ?? 'Tap to update progress',
                onTap: () => context.go('/tasks/${task.id}'),
              ),
        ],
      ),
    );
  }
}

class _NeedsMyActionSection extends StatelessWidget {
  const _NeedsMyActionSection({
    required this.reviewTasks,
    required this.blockedTasks,
    required this.pendingHandoffTasks,
  });

  final List<HackTask> reviewTasks;
  final List<HackTask> blockedTasks;
  final List<HackTask> pendingHandoffTasks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final totalCount =
        reviewTasks.length + blockedTasks.length + pendingHandoffTasks.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Needs my action',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$totalCount',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (totalCount == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Nothing waiting on you right now.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else ...[
            for (final task in pendingHandoffTasks)
              _ActionRow(
                icon: Icons.handshake_outlined,
                badgeLabel: 'Needs your confirmation',
                badgeColor: colorScheme.secondaryContainer,
                badgeTextColor: colorScheme.onSecondaryContainer,
                title: task.title,
                subtitle: task.handoffNotes ??
                    'Upstream work approved — confirm receipt.',
                onTap: () => context.go('/tasks/${task.id}'),
              ),
            for (final task in reviewTasks)
              _ActionRow(
                icon: Icons.rate_review_outlined,
                badgeLabel: 'Ready for review',
                badgeColor: colorScheme.primaryContainer,
                badgeTextColor: colorScheme.onPrimaryContainer,
                title: task.title,
                subtitle: task.handoffNotes ??
                    'Human review required before approval.',
                onTap: () => context.go('/tasks/${task.id}'),
              ),
            for (final task in blockedTasks)
              _ActionRow(
                icon: Icons.block_outlined,
                badgeLabel: 'Blocked',
                badgeColor: colorScheme.errorContainer,
                badgeTextColor: colorScheme.onErrorContainer,
                title: task.title,
                subtitle: 'Resolve dependency or blocker to continue.',
                onTap: () => context.go('/tasks/${task.id}'),
              ),
          ],
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.badgeLabel,
    required this.badgeColor,
    required this.badgeTextColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String badgeLabel;
  final Color badgeColor;
  final Color badgeTextColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    badgeLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeTextColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveHackathonsSection extends StatelessWidget {
  const _ActiveHackathonsSection({
    required this.hackathons,
    required this.milestones,
  });

  final List<Hackathon> hackathons;
  final List<Milestone> milestones;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Active hackathons',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.go('/hackathons'),
                child: const Text('All'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (hackathons.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No active hackathons yet.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final h in hackathons) ...[
              _HackathonSummaryCard(
                hackathon: h,
                milestones:
                    milestones.where((m) => m.hackathonId == h.id).toList(),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _HackathonSummaryCard extends StatelessWidget {
  const _HackathonSummaryCard({
    required this.hackathon,
    required this.milestones,
  });

  final Hackathon hackathon;
  final List<Milestone> milestones;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final submittedCount = milestones
        .where(
          (m) =>
              m.status == MilestoneStatus.submitted ||
              m.status == MilestoneStatus.confirmed,
        )
        .length;

    return Material(
      color: colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.go('/hackathons/${hackathon.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hackathon.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    hackathon.participationStatus.name.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${hackathon.organizer ?? 'Independent'} · ${hackathon.timezone}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$submittedCount / ${milestones.length} milestones submitted',
                style: AppTypography.monoSm(colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MilestoneStatusChip extends StatelessWidget {
  const _MilestoneStatusChip({required this.status});

  final MilestoneStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final (label, bg, fg) = switch (status) {
      MilestoneStatus.notStarted => (
          'Not started',
          colorScheme.surfaceContainerHigh,
          colorScheme.onSurfaceVariant,
        ),
      MilestoneStatus.inProgress => (
          'In progress',
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
        ),
      MilestoneStatus.readyToSubmit => (
          'Prepared',
          colorScheme.secondaryContainer,
          colorScheme.onSecondaryContainer,
        ),
      MilestoneStatus.submitted => (
          'Submitted',
          colorScheme.tertiaryContainer,
          colorScheme.onTertiaryContainer,
        ),
      MilestoneStatus.confirmed => (
          'Confirmed',
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

String _formatCountdown(Duration d) {
  if (d.isNegative) {
    final abs = d.abs();
    if (abs.inDays > 0) return '${abs.inDays}d ${abs.inHours % 24}h overdue';
    if (abs.inHours > 0) {
      return '${abs.inHours}h ${abs.inMinutes % 60}m overdue';
    }
    return '${abs.inMinutes}m overdue';
  }
  if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h left';
  if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m left';
  return '${d.inMinutes}m left';
}

String _formatUtcIsoShort(DateTime dt) {
  final u = dt.toUtc();
  final y = u.year.toString().padLeft(4, '0');
  final mo = u.month.toString().padLeft(2, '0');
  final d = u.day.toString().padLeft(2, '0');
  final h = u.hour.toString().padLeft(2, '0');
  final mi = u.minute.toString().padLeft(2, '0');
  return '$y-$mo-$d $h:$mi UTC';
}
