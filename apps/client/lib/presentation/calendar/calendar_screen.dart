import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:hackmate/presentation/tasks/task_detail_screen.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';

class _CalendarEntry {
  const _CalendarEntry({
    required this.dueAt,
    required this.timezone,
    required this.title,
    required this.subtitle,
    required this.isMilestone,
    required this.statusLabel,
    required this.statusTone,
    required this.statusIcon,
    required this.route,
  });

  final DateTime dueAt;
  final String timezone;
  final String title;
  final String subtitle;
  final bool isMilestone;
  final String statusLabel;
  final StatusTone statusTone;
  final IconData statusIcon;
  final String route;
}

/// Chronological schedule of upcoming milestone and task deadlines grouped by date.
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final milestones = ref.watch(milestonesProvider);
    final tasks = ref.watch(tasksProvider);
    final hackathons = ref.watch(hackathonsProvider);
    final currentUser = ref.watch(authUserProvider).valueOrNull;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final hackathonNames = <String, String>{
      for (final h in hackathons) h.id: h.name,
    };

    final entries = <_CalendarEntry>[
      for (final ms in milestones)
        _CalendarEntry(
          dueAt: ms.dueAt,
          timezone: ms.timezone,
          title: ms.title,
          subtitle: hackathonNames[ms.hackathonId] ?? 'Hackathon milestone',
          isMilestone: true,
          statusLabel: _milestoneStatusLabel(ms.status),
          statusTone: _milestoneStatusTone(ms.status),
          statusIcon: _milestoneStatusIcon(ms.status),
          route: '/hackathons/${ms.hackathonId}/milestones/${ms.id}',
        ),
      for (final task in tasks)
        if (task.dueAt != null)
          _CalendarEntry(
            dueAt: task.dueAt!,
            timezone: task.timezone,
            title: task.title,
            subtitle: hackathonNames[task.hackathonId] ?? 'Task deadline',
            isMilestone: false,
            statusLabel: taskStatusBadgeInfo(task.status).label,
            statusTone: taskStatusBadgeInfo(task.status).tone,
            statusIcon: taskStatusBadgeInfo(task.status).icon,
            route: '/tasks/${task.id}',
          ),
    ]..sort((a, b) => a.dueAt.compareTo(b.dueAt));

    final grouped = <DateTime, List<_CalendarEntry>>{};
    for (final entry in entries) {
      final local = entry.dueAt.toLocal();
      final dayKey = DateTime(local.year, local.month, local.day);
      grouped.putIfAbsent(dayKey, () => <_CalendarEntry>[]).add(entry);
    }
    final sortedDays = grouped.keys.toList()..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionHeader(
            title: 'Calendar',
            subtitle:
                'Milestones & task deadlines · Local timezone: ${currentUser?.timezone ?? 'UTC'}',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (sortedDays.isEmpty)
            const EmptyState(
              icon: Symbols.calendar_today_rounded,
              title: 'No scheduled deadlines',
              message:
                  'Upcoming hackathon milestones and task due dates will appear here.',
            )
          else
            ...sortedDays.map((day) {
              final dayEntries = grouped[day]!;
              final dayLabel = DateFormat('EEEE, MMM d, yyyy').format(day);
              final monthShort = DateFormat('MMM').format(day).toUpperCase();
              final dayNum = DateFormat('dd').format(day);
              final cs = Theme.of(context).colorScheme;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text(
                                monthShort,
                                style: textTheme.labelSmall?.copyWith(
                                  color: cs.onPrimaryContainer,
                                  fontSize: 10,
                                  height: 1.0,
                                ),
                              ),
                              Text(
                                dayNum,
                                style: textTheme.titleSmall?.copyWith(
                                  color: cs.onPrimaryContainer,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(dayLabel, style: textTheme.titleMedium),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ...dayEntries.map((entry) {
                      final timeStr =
                          DateFormat('HH:mm').format(entry.dueAt.toLocal());
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: HackMateCard(
                          onTap: () => context.push(entry.route),
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              SizedBox(
                                width: 96,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      timeStr,
                                      style: AppTypography.monoMd(
                                        colors.primary,
                                      ),
                                    ),
                                    Text(
                                      entry.timezone,
                                      style: AppTypography.monoSm(
                                        colors.onSurfaceVariant,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Wrap(
                                      spacing: AppSpacing.xs,
                                      runSpacing: AppSpacing.xs,
                                      children: <Widget>[
                                        StatusBadge(
                                          label: entry.isMilestone
                                              ? 'Milestone'
                                              : 'Task',
                                          tone: entry.isMilestone
                                              ? StatusTone.primary
                                              : StatusTone.neutral,
                                          icon: entry.isMilestone
                                              ? Symbols.flag_rounded
                                              : Symbols.check_box_rounded,
                                        ),
                                        StatusBadge(
                                          label: entry.statusLabel,
                                          tone: entry.statusTone,
                                          icon: entry.statusIcon,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      entry.title,
                                      style: textTheme.titleSmall,
                                    ),
                                    Text(
                                      entry.subtitle,
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Symbols.chevron_right_rounded,
                                color: colors.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  String _milestoneStatusLabel(MilestoneStatus status) {
    return switch (status) {
      MilestoneStatus.notStarted => 'Not started',
      MilestoneStatus.inProgress => 'In progress',
      MilestoneStatus.readyToSubmit => 'Prepared',
      MilestoneStatus.submitted => 'Submitted',
      MilestoneStatus.confirmed => 'Confirmed',
    };
  }

  StatusTone _milestoneStatusTone(MilestoneStatus status) {
    return switch (status) {
      MilestoneStatus.notStarted => StatusTone.neutral,
      MilestoneStatus.inProgress => StatusTone.primary,
      MilestoneStatus.readyToSubmit => StatusTone.warning,
      MilestoneStatus.submitted => StatusTone.info,
      MilestoneStatus.confirmed => StatusTone.success,
    };
  }

  IconData _milestoneStatusIcon(MilestoneStatus status) {
    return switch (status) {
      MilestoneStatus.notStarted => Symbols.radio_button_unchecked_rounded,
      MilestoneStatus.inProgress => Symbols.timelapse_rounded,
      MilestoneStatus.readyToSubmit => Symbols.inventory_2_rounded,
      MilestoneStatus.submitted => Symbols.outbox_rounded,
      MilestoneStatus.confirmed => Symbols.verified_rounded,
    };
  }
}
