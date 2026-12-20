import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/domain/models/models.dart';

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

  EventFormat _format = EventFormat.online;
  ParticipationStatus _participationStatus = ParticipationStatus.registered;
  String _timezone = 'Asia/Kolkata';
  DateTime? _startsAt;
  DateTime? _endsAt;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _organizerController.dispose();
    _descriptionController.dispose();
    _websiteUrlController.dispose();
    _submissionUrlController.dispose();
    _locationController.dispose();
    super.dispose();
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

      ref.read(hackathonsProvider.notifier).addHackathon(hackathon);
      if (mounted) {
        context.go('/hackathons/$id');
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

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back to hackathons',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.go('/hackathons'),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Add hackathon',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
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
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _organizerController,
                        decoration: const InputDecoration(
                          labelText: 'Organizer',
                          hintText: 'e.g. Meridian Labs',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText:
                              'Track, theme, or judging criteria notes...',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<EventFormat>(
                              value: _format,
                              decoration: const InputDecoration(
                                labelText: 'Format',
                              ),
                              items: EventFormat.values
                                  .map(
                                    (f) => DropdownMenuItem(
                                      value: f,
                                      child: Text(f.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _format = value);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<ParticipationStatus>(
                              value: _participationStatus,
                              decoration: const InputDecoration(
                                labelText: 'Participation',
                              ),
                              items: ParticipationStatus.values
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _participationStatus = value);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      if (_format != EventFormat.online) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _locationController,
                          decoration: const InputDecoration(
                            labelText: 'Venue / City',
                            hintText: 'e.g. Bengaluru, India',
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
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
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickDate(isStart: true),
                              icon: const Icon(Icons.event_outlined, size: 18),
                              label: Text(
                                _startsAt == null
                                    ? 'Start date'
                                    : _formatDate(_startsAt!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickDate(isStart: false),
                              icon: const Icon(Icons.event_outlined, size: 18),
                              label: Text(
                                _endsAt == null
                                    ? 'End date'
                                    : _formatDate(_endsAt!),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _websiteUrlController,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Event website URL',
                          hintText: 'https://...',
                        ),
                        validator: _validateOptionalUrl,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _submissionUrlController,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Submission portal URL',
                          hintText: 'https://devpost.com/...',
                        ),
                        validator: _validateOptionalUrl,
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => context.go('/hackathons'),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: _isSubmitting ? null : _submit,
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Create hackathon'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year}-${u.month.toString().padLeft(2, '0')}-${u.day.toString().padLeft(2, '0')}';
  }
}
