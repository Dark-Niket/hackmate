import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:intl/intl.dart';

/// Displays connected Git repository summary and chronological webhook activity.
class GitActivityScreen extends ConsumerWidget {
  const GitActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(gitSummaryProvider);
    final events = ref.watch(gitEventsProvider);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final sortedEvents = List<GitEvent>.from(events)
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SectionHeader(
            title: 'Git activity',
            subtitle: 'Repository evidence & branch/PR events',
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.infoContainer,
              borderRadius: BorderRadius.circular(AppRadius.lg),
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
                    'Git pushes and pull requests are activity evidence only — '
                    'pushes do not approve or complete tasks. Human review is required.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onInfoContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _RepositorySummaryCard(
            summary: summary,
            colors: colors,
            textTheme: textTheme,
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Recent Git events', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          if (sortedEvents.isEmpty)
            const EmptyState(
              icon: Icons.code_off,
              title: 'No Git events recorded',
              message:
                  'Push a branch or open a pull request to see repository activity.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sortedEvents.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                return _GitEventCard(
                  event: sortedEvents[index],
                  colors: colors,
                  textTheme: textTheme,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _RepositorySummaryCard extends StatelessWidget {
  const _RepositorySummaryCard({
    required this.summary,
    required this.colors,
    required this.textTheme,
  });

  final GitRepositorySummary summary;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final lastPushLabel =
        DateFormat('MMM d, yyyy · HH:mm').format(summary.lastPushAt.toLocal());

    return HackMateCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.folder_outlined, size: 18, color: colors.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  summary.fullName,
                  style: textTheme.titleMedium,
                ),
              ),
              const StatusBadge(
                label: 'Connected',
                tone: StatusTone.success,
                icon: Icons.link,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xl,
            runSpacing: AppSpacing.md,
            children: <Widget>[
              _MetricItem(
                label: 'Default branch',
                value: summary.defaultBranch,
                mono: true,
                colors: colors,
                textTheme: textTheme,
              ),
              _MetricItem(
                label: 'Branches',
                value: '${summary.branchesCount}',
                mono: true,
                colors: colors,
                textTheme: textTheme,
              ),
              _MetricItem(
                label: 'Open pull requests',
                value: '${summary.openPullRequestsCount}',
                mono: true,
                colors: colors,
                textTheme: textTheme,
              ),
              _MetricItem(
                label: 'Last push',
                value: lastPushLabel,
                mono: true,
                colors: colors,
                textTheme: textTheme,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({
    required this.label,
    required this.value,
    required this.mono,
    required this.colors,
    required this.textTheme,
  });

  final String label;
  final String value;
  final bool mono;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: textTheme.labelMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: mono
              ? AppTypography.monoMd(colors.onSurface)
              : textTheme.titleSmall,
        ),
      ],
    );
  }
}

class _GitEventCard extends StatelessWidget {
  const _GitEventCard({
    required this.event,
    required this.colors,
    required this.textTheme,
  });

  final GitEvent event;
  final AppColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final isPullRequest = event.eventType == 'pull_request';
    final timeLabel =
        DateFormat('MMM d · HH:mm').format(event.occurredAt.toLocal());

    return HackMateCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              StatusBadge(
                label: isPullRequest ? 'Pull request' : 'Push',
                tone: isPullRequest ? StatusTone.primary : StatusTone.info,
                icon: isPullRequest ? Icons.merge_type : Icons.upload_outlined,
              ),
              const SizedBox(width: AppSpacing.sm),
              if (event.pullRequestNumber != null) ...<Widget>[
                Text(
                  '#${event.pullRequestNumber}',
                  style: AppTypography.monoSm(colors.primary),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              if (event.commitSha != null)
                Text(
                  event.commitSha!.length > 7
                      ? event.commitSha!.substring(0, 7)
                      : event.commitSha!,
                  style: AppTypography.monoSm(colors.onSurfaceVariant),
                ),
              const Spacer(),
              Text(
                timeLabel,
                style: AppTypography.monoSm(colors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(event.summary, style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              Text(
                'Actor: @${event.actorLogin}',
                style: textTheme.bodySmall,
              ),
              if (event.refName != null)
                Text(
                  event.refName!,
                  style: AppTypography.monoSm(colors.onSurfaceVariant),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
