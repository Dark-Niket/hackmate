import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/data/repositories/supabase_hackathon_repository.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:material_symbols_icons/symbols.dart';

const List<String> _formTimezones = [
  'UTC',
  'America/Los_Angeles',
  'America/New_York',
  'Europe/London',
  'Europe/Berlin',
  'Asia/Kolkata',
  'Asia/Tokyo',
  'Australia/Sydney',
];

/// Form screen for creating a new hackathon workspace entry.
class HackathonFormScreen extends ConsumerStatefulWidget {
  const HackathonFormScreen({super.key});

  @override
  ConsumerState<HackathonFormScreen> createState() =>
      _HackathonFormScreenState();
}

class _HackathonFormScreenState extends ConsumerState<HackathonFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _organizerController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _websiteUrlController = TextEditingController();
  final _submissionUrlController = TextEditingController();
  final _locationController = TextEditingController();
  final _aiUrlController = TextEditingController();
  final _aiRawTextController = TextEditingController();

  EventFormat _format = EventFormat.online;
  ParticipationStatus _participationStatus = ParticipationStatus.registered;
  String _timezone = 'Asia/Kolkata';
  DateTime? _startsAt;
  DateTime? _endsAt;
  bool _isSubmitting = false;
  bool _isExtracting = false;
  bool _showRawTextInput = false;
  String? _extractError;
  List<String> _extractWarnings = const [];
  List<ExtractedMilestoneDraft> _extractedMilestones = const [];

  @override
  void dispose() {
    _nameController.dispose();
    _organizerController.dispose();
    _descriptionController.dispose();
    _websiteUrlController.dispose();
    _submissionUrlController.dispose();
    _locationController.dispose();
    _aiUrlController.dispose();
    _aiRawTextController.dispose();
    super.dispose();
  }

  Future<void> _extractFromUrlOrText() async {
    final url = _aiUrlController.text.trim();
    final rawText = _aiRawTextController.text.trim();
    if (url.isEmpty && rawText.isEmpty) {
      setState(() {
        _extractError = 'Paste a hackathon URL (e.g. Unstop) or page text.';
      });
      return;
    }

    setState(() {
      _isExtracting = true;
      _extractError = null;
      _extractWarnings = const [];
    });

    try {
      final isDemo = ref.read(isDemoSessionProvider);
      final ExtractedHackathonResult result;
      if (isDemo) {
        result = ExtractedHackathonResult(
          name: url.contains('unstop')
              ? 'Unstop Hackathon (Demo Preview)'
              : 'Extracted Hackathon (Demo Preview)',
          organizer: 'Demo Organizer',
          description:
              'Extracted in demo mode. Sign in for live website extraction.',
          websiteUrl: url.isNotEmpty ? url : null,
          submissionUrl: url.isNotEmpty ? url : null,
          format: EventFormat.online,
          timezone: 'Asia/Kolkata',
          startsAt: DateTime.now().toUtc().add(const Duration(days: 7)),
          endsAt: DateTime.now().toUtc().add(const Duration(days: 9)),
          milestones: [
            ExtractedMilestoneDraft(
              title: 'Registration closes',
              category: MilestoneCategory.registration,
              dueAt: DateTime.now().toUtc().add(const Duration(days: 4)),
              timezone: 'Asia/Kolkata',
              sourceSnippet: 'Demo preview — verify dates before saving',
              confidence: 'medium',
            ),
            ExtractedMilestoneDraft(
              title: 'PPT / Idea submission',
              category: MilestoneCategory.pptSubmission,
              dueAt: DateTime.now().toUtc().add(const Duration(days: 6)),
              timezone: 'Asia/Kolkata',
              sourceSnippet: 'Demo preview — verify dates before saving',
              confidence: 'medium',
            ),
          ],
          warnings: const [
            'Demo mode: sign in with Supabase for live website extraction.',
          ],
        );
      } else {
        final repo = ref.read(supabaseHackathonRepositoryProvider);
        result = await repo.extractFromUrlOrText(
          url: url,
          rawText: rawText,
        );
      }

      if (!mounted) return;
      setState(() {
        if ((result.name ?? '').isNotEmpty) {
          _nameController.text = result.name!;
        }
        if ((result.organizer ?? '').isNotEmpty) {
          _organizerController.text = result.organizer!;
        }
        if ((result.description ?? '').isNotEmpty) {
          _descriptionController.text = result.description!;
        }
        if ((result.websiteUrl ?? '').isNotEmpty) {
          _websiteUrlController.text = result.websiteUrl!;
        }
        if ((result.submissionUrl ?? '').isNotEmpty) {
          _submissionUrlController.text = result.submissionUrl!;
        }
        if ((result.location ?? '').isNotEmpty) {
          _locationController.text = result.location!;
        }
        _format = result.format;
        if (_formTimezones.contains(result.timezone)) {
          _timezone = result.timezone;
        }
        _startsAt = result.startsAt ?? _startsAt;
        _endsAt = result.endsAt ?? _endsAt;
        _extractedMilestones = result.milestones;
        _extractWarnings = result.warnings;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _extractError = error.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isExtracting = false);
      }
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_startsAt ?? DateTime.now())
        : (_endsAt ?? _startsAt ?? DateTime.now().add(const Duration(days: 2)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2032),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startsAt = picked.toUtc();
      } else {
        _endsAt = picked.toUtc();
      }
    });
  }

  String? _validateOptionalUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return 'Enter a valid URL starting with http:// or https://';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_startsAt != null && _endsAt != null && _endsAt!.isBefore(_startsAt!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date cannot be before start date.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final id = 'hack-${DateTime.now().millisecondsSinceEpoch}';
      final hackathon = Hackathon(
        id: id,
        teamId: null,
        name: _nameController.text.trim(),
        organizer: _organizerController.text.trim().isEmpty
            ? null
            : _organizerController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        websiteUrl: _websiteUrlController.text.trim().isEmpty
            ? null
            : _websiteUrlController.text.trim(),
        submissionUrl: _submissionUrlController.text.trim().isEmpty
            ? null
            : _submissionUrlController.text.trim(),
        format: _format,
        location: _format == EventFormat.online
            ? null
            : (_locationController.text.trim().isEmpty
                ? null
                : _locationController.text.trim()),
        timezone: _timezone,
        startsAt: _startsAt,
        endsAt: _endsAt,
        participationStatus: _participationStatus,
        createdAt: DateTime.now().toUtc(),
      );

      final notifier = ref.read(hackathonsProvider.notifier);
      final created = await notifier.addHackathon(hackathon);

      final selectedMilestones =
          _extractedMilestones.where((m) => m.selected).toList();
      for (var i = 0; i < selectedMilestones.length; i++) {
        final draft = selectedMilestones[i];
        final milestone = Milestone(
          id: 'ms-${DateTime.now().millisecondsSinceEpoch}-$i',
          hackathonId: created.id,
          title: draft.title,
          category: draft.category,
          description: draft.description,
          dueAt: draft.dueAt,
          timezone: draft.timezone,
          sourceUrl: _websiteUrlController.text.trim().isEmpty
              ? null
              : _websiteUrlController.text.trim(),
          sourceNote: draft.sourceSnippet,
          requiredFormat: draft.requiredFormat,
          submissionPortalUrl: _submissionUrlController.text.trim().isEmpty
              ? null
              : _submissionUrlController.text.trim(),
          status: MilestoneStatus.notStarted,
        );
        await ref.read(milestonesProvider.notifier).addMilestone(milestone);
      }

      if (mounted) {
        context.go('/hackathons/${created.id}');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDesktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.desktop;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add hackathon'),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isDesktop ? 24 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Symbols.auto_awesome_rounded,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Auto-fill deadlines from URL',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  Text(
                                    'Paste an Unstop, Devpost, or event link.',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _aiUrlController,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Hackathon website URL',
                            hintText: 'https://unstop.com/hackathons/...',
                          ),
                        ),
                        if (_showRawTextInput) ...[
                          const SizedBox(height: 10),
                          TextField(
                            controller: _aiRawTextController,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              labelText: 'Pasted page text or email (optional)',
                              hintText:
                                  'If a site blocks fetching, copy & paste the '
                                  'dates/rounds text here.',
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton(
                              onPressed: _isExtracting
                                  ? null
                                  : () {
                                      setState(() {
                                        _showRawTextInput = !_showRawTextInput;
                                      });
                                    },
                              child: Text(
                                _showRawTextInput
                                    ? 'Hide pasted text'
                                    : 'Site blocked? Paste text instead',
                              ),
                            ),
                            FilledButton.tonalIcon(
                              onPressed:
                                  _isExtracting ? null : _extractFromUrlOrText,
                              icon: _isExtracting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Symbols.auto_awesome_rounded,
                                      size: 16,
                                    ),
                              label: Text(
                                _isExtracting
                                    ? 'Extracting...'
                                    : 'Extract deadlines',
                              ),
                            ),
                          ],
                        ),
                        if (_extractError != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _extractError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                        for (final warning in _extractWarnings) ...[
                          const SizedBox(height: 8),
                          Text(
                            warning,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (_extractedMilestones.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Confirm deadlines '
                            '(${_selectedCount()}/${_extractedMilestones.length})',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          for (var i = 0; i < _extractedMilestones.length; i++)
                            CheckboxListTile(
                              value: _extractedMilestones[i].selected,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(_extractedMilestones[i].title),
                              subtitle: Text(
                                _milestoneSubtitle(_extractedMilestones[i]),
                                style: theme.textTheme.bodySmall,
                              ),
                              onChanged: (checked) =>
                                  _toggleMilestone(i, checked ?? false),
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            left: AppSpacing.xs,
                            bottom: AppSpacing.sm,
                          ),
                          child: Text(
                            'Basics',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        ExpressiveGroupedSection(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  labelText: 'Hackathon name *',
                                  hintText: 'e.g. Meridian Global Hackathon',
                                ),
                                validator: (value) {
                                  if (value?.trim().isEmpty ?? true) {
                                    return 'Hackathon name is required.';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: TextFormField(
                                controller: _organizerController,
                                decoration: const InputDecoration(
                                  labelText: 'Organizer',
                                  hintText: 'e.g. Meridian Labs',
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: TextFormField(
                                controller: _descriptionController,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Description',
                                  hintText:
                                      'Track, theme, or judging criteria notes...',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: AppSpacing.xs,
                            bottom: AppSpacing.sm,
                          ),
                          child: Text(
                            'Schedule & format',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        ExpressiveGroupedSection(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Format',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Wrap(
                                    spacing: AppSpacing.sm,
                                    runSpacing: AppSpacing.sm,
                                    children: [
                                      for (final f in EventFormat.values)
                                        ExpressiveTogglePill(
                                          label: f.name.toUpperCase(),
                                          selected: _format == f,
                                          onTap: () =>
                                              setState(() => _format = f),
                                        ),
                                    ],
                                  ),
                                  if (_format != EventFormat.online) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    TextFormField(
                                      controller: _locationController,
                                      decoration: const InputDecoration(
                                        labelText: 'Venue / City',
                                        hintText: 'e.g. Bengaluru, India',
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Participation',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Wrap(
                                    spacing: AppSpacing.sm,
                                    runSpacing: AppSpacing.sm,
                                    children: [
                                      for (final s
                                          in ParticipationStatus.values)
                                        ExpressiveTogglePill(
                                          label: s.name.toUpperCase(),
                                          selected: _participationStatus == s,
                                          onTap: () => setState(
                                            () => _participationStatus = s,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  DropdownButtonFormField<String>(
                                    value: _timezone,
                                    decoration: const InputDecoration(
                                      labelText: 'Primary timezone (IANA)',
                                    ),
                                    items: _formTimezones
                                        .map(
                                          (tz) => DropdownMenuItem(
                                            value: tz,
                                            child: Text(
                                              tz,
                                              style: AppTypography.monoMd(
                                                colorScheme.onSurface,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (value) {
                                      if (value != null) {
                                        setState(() => _timezone = value);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _DatePickCard(
                                          label: 'Start date',
                                          value: _startsAt == null
                                              ? 'Select'
                                              : _formatDate(_startsAt!),
                                          onTap: () => _pickDate(isStart: true),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: _DatePickCard(
                                          label: 'End date',
                                          value: _endsAt == null
                                              ? 'Select'
                                              : _formatDate(_endsAt!),
                                          onTap: () =>
                                              _pickDate(isStart: false),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: AppSpacing.xs,
                            bottom: AppSpacing.sm,
                          ),
                          child: Text(
                            'Links',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        ExpressiveGroupedSection(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: TextFormField(
                                controller: _websiteUrlController,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText: 'Event website URL',
                                  hintText: 'https://...',
                                ),
                                validator: _validateOptionalUrl,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: TextFormField(
                                controller: _submissionUrlController,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText: 'Submission portal URL',
                                  hintText: 'https://devpost.com/...',
                                ),
                                validator: _validateOptionalUrl,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Material(
        color: colorScheme.surfaceContainerHigh,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed:
                        _isSubmitting ? null : () => context.go('/hackathons'),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _isSubmitting ? null : _submit,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Symbols.rocket_launch_rounded, size: 18),
                    label: const Text('Create hackathon'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int _selectedCount() => _extractedMilestones.where((m) => m.selected).length;

  void _toggleMilestone(int index, bool selected) {
    final updated = List<ExtractedMilestoneDraft>.from(_extractedMilestones);
    updated[index] = updated[index].copyWith(selected: selected);
    setState(() => _extractedMilestones = updated);
  }

  String _milestoneSubtitle(ExtractedMilestoneDraft draft) {
    final base = '${_formatDateTime(draft.dueAt)} (${draft.timezone})';
    final snippet = draft.sourceSnippet;
    if (snippet == null || snippet.isEmpty) return base;
    return '$base\n"$snippet"';
  }

  String _formatDate(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year}-${u.month.toString().padLeft(2, '0')}-${u.day.toString().padLeft(2, '0')}';
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}

class _DatePickCard extends StatelessWidget {
  const _DatePickCard({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final radius = BorderRadius.circular(AppRadius.md);

    return ExpressivePressable(
      onTap: onTap,
      child: Material(
        color: cs.surfaceContainerHigh,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Symbols.event_rounded,
                      size: 16,
                      color: cs.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  value,
                  style: AppTypography.monoMd(cs.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
