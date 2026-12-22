import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/domain/models/models.dart';

/// Milestone detail screen clearly separating Prepared (`readyToSubmit`),
/// Submitted (`submitted` with evidence URL & timestamp), and Confirmed
/// (`confirmed` with confirmation reference).
class MilestoneDetailScreen extends ConsumerStatefulWidget {
  const MilestoneDetailScreen({
    super.key,
    required this.hackathonId,
    required this.milestoneId,
  });

  final String hackathonId;
  final String milestoneId;

  @override
  ConsumerState<MilestoneDetailScreen> createState() =>
      _MilestoneDetailScreenState();
}

class _MilestoneDetailScreenState extends ConsumerState<MilestoneDetailScreen> {
  final _evidenceFormKey = GlobalKey<FormState>();
  final _evidenceController = TextEditingController();
  final _confirmFormKey = GlobalKey<FormState>();
  final _confirmRefController = TextEditingController();

  @override
  void dispose() {
    _evidenceController.dispose();
    _confirmRefController.dispose();
    super.dispose();
  }

  void _setSimpleStatus(Milestone milestone, MilestoneStatus status) {
    final trimmed = _evidenceController.text.trim();
    final updated = milestone.copyWith(
      status: status,
      submittedAt: status == MilestoneStatus.submitted
          ? (milestone.submittedAt ?? DateTime.now().toUtc())
          : milestone.submittedAt,
      evidenceUrl: trimmed.isEmpty ? milestone.evidenceUrl : trimmed,
    );
    ref.read(milestonesProvider.notifier).updateMilestone(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Milestone updated.')),
    );
  }

  void _markPrepared(Milestone milestone) {
    ref.read(milestonesProvider.notifier).updateMilestone(
          milestone.copyWith(status: MilestoneStatus.readyToSubmit),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Milestone marked as Prepared (not yet submitted).'),
      ),
    );
  }

  Future<void> _recordSubmission(Milestone milestone) async {
    if (!(_evidenceFormKey.currentState?.validate() ?? false)) return;
    final url = _evidenceController.text.trim();
    try {
      await ref.read(milestonesProvider.notifier).recordSubmission(
            milestone: milestone,
            targetStatus: MilestoneStatus.submitted,
            evidenceUrl: url,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Submission recorded with link/proof.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not record submission: $error')),
        );
      }
    }
  }

  Future<void> _recordConfirmation(Milestone milestone) async {
    if (!(_confirmFormKey.currentState?.validate() ?? false)) return;
    final reference = _confirmRefController.text.trim();
    try {
      await ref.read(milestonesProvider.notifier).recordSubmission(
            milestone: milestone,
            targetStatus: MilestoneStatus.confirmed,
            confirmationReference: reference,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Milestone confirmed with receipt reference.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not confirm milestone: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final developerMode = ref.watch(developerModeProvider);
    final isDesktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.desktop;

    final milestones = ref.watch(milestonesProvider);
    final milestone =
        milestones.where((m) => m.id == widget.milestoneId).firstOrNull;
    final hackathon = ref
        .watch(hackathonsProvider)
        .where((h) => h.id == widget.hackathonId)
        .firstOrNull;

    if (milestone == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_off,
                size: 36,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text('Milestone not found', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () =>
                    context.go('/hackathons/${widget.hackathonId}'),
                child: const Text('Back to hackathon'),
              ),
            ],
          ),
        ),
      );
    }

    final isPrepared = milestone.status == MilestoneStatus.readyToSubmit ||
        milestone.status == MilestoneStatus.submitted ||
        milestone.status == MilestoneStatus.confirmed;
    final isSubmitted = milestone.status == MilestoneStatus.submitted ||
        milestone.status == MilestoneStatus.confirmed;
    final isConfirmed = milestone.status == MilestoneStatus.confirmed;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back to hackathon',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () =>
                        context.go('/hackathons/${widget.hackathonId}'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hackathon != null)
                          Text(
                            hackathon.name,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        Text(
                          milestone.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Deadline & metadata summary
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Deadline',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatDateTime(milestone.dueAt)} (${milestone.timezone})',
                          style: AppTypography.monoMd(colorScheme.onSurface),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Category',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          milestone.category.name,
                          style: AppTypography.monoMd(colorScheme.onSurface),
                        ),
                      ],
                    ),
                    if (milestone.requiredFormat != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Required format',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            milestone.requiredFormat!,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    if (milestone.submissionPortalUrl != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Submission portal',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            milestone.submissionPortalUrl!,
                            style: AppTypography.monoSm(
                              colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (!developerMode)
                _SimpleMilestoneStatusCard(
                  milestone: milestone,
                  evidenceController: _evidenceController,
                  onSetStatus: (status) => _setSimpleStatus(milestone, status),
                ),
              if (developerMode) ...[
                _DeveloperStagesSection(
                  milestone: milestone,
                  isPrepared: isPrepared,
                  isSubmitted: isSubmitted,
                  isConfirmed: isConfirmed,
                  evidenceFormKey: _evidenceFormKey,
                  confirmFormKey: _confirmFormKey,
                  evidenceController: _evidenceController,
                  confirmRefController: _confirmRefController,
                  onMarkPrepared: () => _markPrepared(milestone),
                  onRecordSubmission: () => _recordSubmission(milestone),
                  onRecordConfirmation: () => _recordConfirmation(milestone),
                  formatDateTime: _formatDateTime,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year}-${u.month.toString().padLeft(2, '0')}-${u.day.toString().padLeft(2, '0')} '
        '${u.hour.toString().padLeft(2, '0')}:${u.minute.toString().padLeft(2, '0')} UTC';
  }
}

class _DeveloperStagesSection extends StatelessWidget {
  const _DeveloperStagesSection({
    required this.milestone,
    required this.isPrepared,
    required this.isSubmitted,
    required this.isConfirmed,
    required this.evidenceFormKey,
    required this.confirmFormKey,
    required this.evidenceController,
    required this.confirmRefController,
    required this.onMarkPrepared,
    required this.onRecordSubmission,
    required this.onRecordConfirmation,
    required this.formatDateTime,
  });

  final Milestone milestone;
  final bool isPrepared;
  final bool isSubmitted;
  final bool isConfirmed;
  final GlobalKey<FormState> evidenceFormKey;
  final GlobalKey<FormState> confirmFormKey;
  final TextEditingController evidenceController;
  final TextEditingController confirmRefController;
  final VoidCallback onMarkPrepared;
  final VoidCallback onRecordSubmission;
  final VoidCallback onRecordConfirmation;
  final String Function(DateTime) formatDateTime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SubmissionStageCard(
          stepNumber: '1',
          title: 'Prepared (Ready to submit)',
          description:
              'Your files or slides are done and ready. This does not upload them yet.',
          isCompleted: isPrepared,
          isActive: !isPrepared,
          child: isPrepared
              ? Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    const Text('Marked as ready to submit'),
                  ],
                )
              : FilledButton.tonalIcon(
                onPressed: onMarkPrepared,
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
                label: const Text('Mark as prepared'),
              ),
      ),
        const SizedBox(height: 12),

        _SubmissionStageCard(
          stepNumber: '2',
          title: 'Submitted (Evidence & timestamp)',
          description:
              'Record the external portal submission URL or receipt link once uploaded.',
          isCompleted: isSubmitted,
          isActive: isPrepared && !isSubmitted,
          child: isSubmitted
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (milestone.submittedAt != null)
                      Text(
                        'Submitted at: ${formatDateTime(milestone.submittedAt!)} (${milestone.timezone})',
                        style: AppTypography.monoMd(
                          colorScheme.onSurface,
                        ),
                      ),
                    if (milestone.evidenceUrl != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Evidence URL: ${milestone.evidenceUrl!}',
                        style: AppTypography.monoSm(
                          colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                )
              : Form(
                  key: evidenceFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: evidenceController,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Submission evidence URL *',
                          hintText: 'https://devpost.com/software/...',
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Evidence URL is required to record submission.';
                          }
                          final uri = Uri.tryParse(trimmed);
                          if (uri == null ||
                              !uri.hasScheme ||
                              !uri.hasAuthority) {
                            return 'Enter a valid http:// or https:// URL.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: onRecordSubmission,
                          icon:
                              const Icon(Icons.upload_outlined, size: 18),
                          label: const Text('Record submission'),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 12),

        _SubmissionStageCard(
          stepNumber: '3',
          title: 'Confirmed (Portal receipt)',
          description:
              'Verify the organizer portal confirmation email or submission ID.',
          isCompleted: isConfirmed,
          isActive: isSubmitted && !isConfirmed,
          child: isConfirmed
              ? Text(
                  'Confirmation reference: ${milestone.confirmationReference ?? 'Verified'}',
                  style: AppTypography.monoMd(colorScheme.primary)
                      .copyWith(fontWeight: FontWeight.w600),
                )
              : isSubmitted
                  ? Form(
                      key: confirmFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: confirmRefController,
                            style: AppTypography.monoMd(
                              colorScheme.onSurface,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Confirmation reference *',
                              hintText: 'e.g. SUB-2026-94812',
                            ),
                            validator: (value) {
                              if (value?.trim().isEmpty ?? true) {
                                return 'Enter the confirmation ID or receipt reference.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              onPressed: onRecordConfirmation,
                              icon: const Icon(
                                Icons.verified_outlined,
                                size: 18,
                              ),
                              label: const Text('Confirm submission'),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Text(
                      'Record submission first before confirming portal receipt.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
        ),
      ],
    );
  }
}

class _SimpleMilestoneStatusCard extends StatelessWidget {
  const _SimpleMilestoneStatusCard({
    required this.milestone,
    required this.evidenceController,
    required this.onSetStatus,
  });

  final Milestone milestone;
  final TextEditingController evidenceController;
  final ValueChanged<MilestoneStatus> onSetStatus;

  MilestoneStatus get _simpleBucket {
    switch (milestone.status) {
      case MilestoneStatus.submitted:
      case MilestoneStatus.confirmed:
        return MilestoneStatus.submitted;
      case MilestoneStatus.readyToSubmit:
        return MilestoneStatus.readyToSubmit;
      case MilestoneStatus.notStarted:
      case MilestoneStatus.inProgress:
        return MilestoneStatus.notStarted;
    }
  }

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Status',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          SegmentedButton<MilestoneStatus>(
            segments: const [
              ButtonSegment(
                value: MilestoneStatus.notStarted,
                label: Text('Not done'),
              ),
              ButtonSegment(
                value: MilestoneStatus.readyToSubmit,
                label: Text('Ready'),
              ),
              ButtonSegment(
                value: MilestoneStatus.submitted,
                label: Text('Submitted'),
              ),
            ],
            selected: {_simpleBucket},
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) {
                onSetStatus(selection.first);
              }
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: evidenceController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Submission link (optional)',
              hintText: 'https://devpost.com/software/...',
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionStageCard extends StatelessWidget {
  const _SubmissionStageCard({
    required this.stepNumber,
    required this.title,
    required this.description,
    required this.isCompleted,
    required this.isActive,
    required this.child,
  });

  final String stepNumber;
  final String title;
  final String description;
  final bool isCompleted;
  final bool isActive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isActive ? colorScheme.primary : colorScheme.outlineVariant,
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted
                      ? colorScheme.primary
                      : (isActive
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceContainerHigh),
                ),
                child: isCompleted
                    ? Icon(
                        Icons.check,
                        size: 14,
                        color: colorScheme.onPrimary,
                      )
                    : Text(
                        stepNumber,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isActive
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
