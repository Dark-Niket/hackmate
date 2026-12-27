import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Displays hackathon metadata, milestone timeline, and an Add Milestone dialog.
class HackathonDetailScreen extends ConsumerWidget {
  const HackathonDetailScreen({
    super.key,
    required this.hackathonId,
  });

  final String hackathonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDesktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.desktop;

    final hackathons = ref.watch(hackathonsProvider);
    final hackathon = hackathons.where((h) => h.id == hackathonId).firstOrNull;

    if (hackathon == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hackathon')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Symbols.search_off_rounded,
                  size: 36,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text('Hackathon not found', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => context.go('/hackathons'),
                  child: const Text('Back to hackathons'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final milestones = ref
        .watch(milestonesProvider)
        .where((m) => m.hackathonId == hackathonId)
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(
              hackathon.name,
              style: AppTypography.displayEmphasized(
                colorScheme.onSurface,
                size: 26,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      hackathon.participationStatus.name.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              isDesktop ? 24 : 16,
              8,
              isDesktop ? 24 : 16,
              32,
            ),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${hackathon.organizer ?? 'Independent'} · ${hackathon.format.name} · ${hackathon.timezone}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Metadata panel
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (hackathon.description != null &&
                                hackathon.description!.isNotEmpty) ...[
                              Text(
                                hackathon.description!,
                                style: theme.textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 12),
                            ],
                            Wrap(
                              spacing: 24,
                              runSpacing: 10,
                              children: [
                                _MetaItem(
                                  label: 'Timezone',
                                  value: hackathon.timezone,
                                  mono: true,
                                ),
                                if (hackathon.location != null)
                                  _MetaItem(
                                    label: 'Location',
                                    value: hackathon.location!,
                                  ),
                                if (hackathon.websiteUrl != null)
                                  _MetaItem(
                                    label: 'Website',
                                    value: hackathon.websiteUrl!,
                                    mono: true,
                                  ),
                                if (hackathon.submissionUrl != null)
                                  _MetaItem(
                                    label: 'Submission portal',
                                    value: hackathon.submissionUrl!,
                                    mono: true,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (milestones.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        ExpressiveWavyProgressIndicator(
                          value: milestones
                                  .where(
                                    (m) =>
                                        m.status == MilestoneStatus.submitted ||
                                        m.status == MilestoneStatus.confirmed,
                                  )
                                  .length /
                              milestones.length,
                        ),
                      ],
                      const SizedBox(height: 24),

                      // Milestone timeline header
                      Row(
                        children: [
                          Text(
                            'Milestone timeline',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '(${milestones.length})',
                            style: AppTypography.monoSm(
                              colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          FilledButton.icon(
                            onPressed: () => _showAddMilestoneDialog(
                              context,
                              ref,
                              hackathon,
                            ),
                            icon: const Icon(Symbols.add_rounded, size: 18),
                            label: const Text('Add milestone'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (milestones.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(10),
                            border:
                                Border.all(color: colorScheme.outlineVariant),
                          ),
                          child: Text(
                            'No milestones added yet. Add submission cutoffs (e.g. PPT, Demo Video, Final Repo) to track them independently.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (var i = 0; i < milestones.length; i++)
                          _MilestoneTimelineRow(
                            hackathonId: hackathonId,
                            milestone: milestones[i],
                            isLast: i == milestones.length - 1,
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddMilestoneDialog(
    BuildContext context,
    WidgetRef ref,
    Hackathon hackathon,
  ) async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    var selectedCategory = MilestoneCategory.pptSubmission;
    final formatController = TextEditingController();
    final portalController =
        TextEditingController(text: hackathon.submissionUrl ?? '');
    DateTime dueAt = DateTime.now().toUtc().add(const Duration(days: 2));

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Add milestone'),
              content: SizedBox(
                width: 440,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: titleController,
                          decoration: const InputDecoration(
                            labelText: 'Milestone title *',
                            hintText: 'e.g. Pitch Deck (PPT) Submission',
                          ),
                          validator: (v) => (v?.trim().isEmpty ?? true)
                              ? 'Title is required.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<MilestoneCategory>(
                          value: selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: MilestoneCategory.values
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.name),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() => selectedCategory = value);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: formatController,
                          decoration: const InputDecoration(
                            labelText: 'Required format',
                            hintText: 'e.g. PDF max 10MB, 3-min MP4',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: portalController,
                          decoration: const InputDecoration(
                            labelText: 'Submission portal URL',
                            hintText: 'https://...',
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: dialogContext,
                              initialDate: dueAt.toLocal(),
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2032),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                dueAt = DateTime.utc(
                                  picked.year,
                                  picked.month,
                                  picked.day,
                                  23,
                                  59,
                                );
                              });
                            }
                          },
                          icon: const Icon(Symbols.schedule_rounded, size: 18),
                          label: Text(
                            'Due: ${dueAt.year}-${dueAt.month.toString().padLeft(2, '0')}-${dueAt.day.toString().padLeft(2, '0')} 23:59 UTC',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.pop(dialogContext, true);
                    }
                  },
                  child: const Text('Add milestone'),
                ),
              ],
            );
          },
        );
      },
    );

    if (created == true) {
      final milestone = Milestone(
        id: 'ms-${DateTime.now().millisecondsSinceEpoch}',
        hackathonId: hackathon.id,
        title: titleController.text.trim(),
        category: selectedCategory,
        dueAt: dueAt,
        timezone: hackathon.timezone,
        requiredFormat: formatController.text.trim().isEmpty
            ? null
            : formatController.text.trim(),
        submissionPortalUrl: portalController.text.trim().isEmpty
            ? null
            : portalController.text.trim(),
        status: MilestoneStatus.notStarted,
      );
      ref.read(milestonesProvider.notifier).addMilestone(milestone);
    }

    titleController.dispose();
    formatController.dispose();
    portalController.dispose();
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: mono
              ? AppTypography.monoSm(colorScheme.onSurface)
              : theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _MilestoneTimelineRow extends StatelessWidget {
  const _MilestoneTimelineRow({
    required this.hackathonId,
    required this.milestone,
    required this.isLast,
  });

  final String hackathonId;
  final Milestone milestone;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isDone = milestone.status == MilestoneStatus.submitted ||
        milestone.status == MilestoneStatus.confirmed;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(top: 18),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerHighest,
                    border: Border.all(
                      color: isDone ? colorScheme.primary : colorScheme.outline,
                      width: 2,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  onTap: () => context.push(
                    '/hackathons/$hackathonId/milestones/${milestone.id}',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md + 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                milestone.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_formatDateTime(milestone.dueAt)} (${milestone.timezone})',
                                style: AppTypography.monoSm(
                                  colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _StatusBadge(status: milestone.status),
                        const SizedBox(width: 8),
                        Icon(
                          Symbols.chevron_right_rounded,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year}-${u.month.toString().padLeft(2, '0')}-${u.day.toString().padLeft(2, '0')} '
        '${u.hour.toString().padLeft(2, '0')}:${u.minute.toString().padLeft(2, '0')} UTC';
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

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
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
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
