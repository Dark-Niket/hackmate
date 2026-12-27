import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';

enum _WorkspaceChoice { personal, createTeam, joinInvite }

const List<String> _commonTimezones = [
  'UTC',
  'America/Los_Angeles',
  'America/New_York',
  'Europe/London',
  'Europe/Berlin',
  'Asia/Kolkata',
  'Asia/Tokyo',
  'Australia/Sydney',
];

/// Workspace onboarding for timezone, honest notification opt-in, and team setup.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _teamNameController = TextEditingController();
  final _inviteCodeController = TextEditingController();

  String _selectedTimezone = 'Asia/Kolkata';
  bool _notificationsEnabled = true;
  _WorkspaceChoice _workspaceChoice = _WorkspaceChoice.createTeam;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _teamNameController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      final current = ref.read(authUserProvider).valueOrNull ??
          ref.read(authRepositoryProvider).getCurrentUser() ??
          const UserProfile(
            id: 'demo-user',
            displayName: 'Demo Builder',
            email: 'demo@hackmate.dev',
            timezone: 'Asia/Kolkata',
            notificationsEnabled: true,
          );
      ref.read(authUserProvider.notifier).updateProfile(
            current.copyWith(
              timezone: _selectedTimezone,
              notificationsEnabled: _notificationsEnabled,
            ),
          );
      if (mounted) {
        context.go('/');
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

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const BrandMark(),
                          const SizedBox(width: 10),
                          Text(
                            'Workspace setup',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Configure your local timezone, reminder preferences, and team mode.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '1. Local timezone',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Hackathon deadlines are always displayed with an explicit timezone so teammates in different regions never misread a cutoff.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: _selectedTimezone,
                        decoration: const InputDecoration(
                          labelText: 'IANA Timezone',
                        ),
                        items: _commonTimezones
                            .map(
                              (tz) => DropdownMenuItem<String>(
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
                            setState(() => _selectedTimezone = value);
                          }
                        },
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '2. Deadline & handoff notifications',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Enable deadline reminders'),
                              subtitle: const Text(
                                'Local reminders for upcoming milestones and review handoffs.',
                              ),
                              value: _notificationsEnabled,
                              onChanged: (value) {
                                setState(() => _notificationsEnabled = value);
                              },
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'OS limits: Android battery optimization may delay background alarms unless exempted, and Windows toast notifications require system notification permissions. Always verify critical submission cutoffs directly.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '3. Workspace mode',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      _WorkspaceOptionTile(
                        title: 'Personal',
                        subtitle: 'Track solo hackathons and milestones.',
                        selected: _workspaceChoice == _WorkspaceChoice.personal,
                        onTap: () => setState(
                          () => _workspaceChoice = _WorkspaceChoice.personal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _WorkspaceOptionTile(
                        title: 'Create Team',
                        subtitle:
                            'Coordinate tasks, peer reviews, and handoffs with 2–6 builders.',
                        selected:
                            _workspaceChoice == _WorkspaceChoice.createTeam,
                        onTap: () => setState(
                          () => _workspaceChoice = _WorkspaceChoice.createTeam,
                        ),
                      ),
                      if (_workspaceChoice == _WorkspaceChoice.createTeam) ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _teamNameController,
                          decoration: const InputDecoration(
                            labelText: 'Team name',
                            hintText: 'e.g. Meridian Builders',
                          ),
                          validator: (value) {
                            if (_workspaceChoice ==
                                    _WorkspaceChoice.createTeam &&
                                (value?.trim().isEmpty ?? true)) {
                              return 'Enter a team name.';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 8),
                      _WorkspaceOptionTile(
                        title: 'Join via Invite',
                        subtitle: 'Join an existing team using an invite code.',
                        selected:
                            _workspaceChoice == _WorkspaceChoice.joinInvite,
                        onTap: () => setState(
                          () => _workspaceChoice = _WorkspaceChoice.joinInvite,
                        ),
                      ),
                      if (_workspaceChoice == _WorkspaceChoice.joinInvite) ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _inviteCodeController,
                          style: AppTypography.monoMd(colorScheme.onSurface),
                          decoration: const InputDecoration(
                            labelText: 'Invite code',
                            hintText: 'HM-XXXX-XXXX',
                          ),
                          validator: (value) {
                            if (_workspaceChoice ==
                                    _WorkspaceChoice.joinInvite &&
                                (value?.trim().isEmpty ?? true)) {
                              return 'Enter your team invite code.';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _isSubmitting ? null : _completeOnboarding,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Continue to workspace'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed:
                            _isSubmitting ? null : () => context.go('/sign-in'),
                        child: const Text('Back to sign in'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkspaceOptionTile extends StatelessWidget {
  const _WorkspaceOptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: selected
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainerLow,
      borderRadius:
          BorderRadius.circular(selected ? AppRadius.lg : AppRadius.md),
      child: InkWell(
        borderRadius:
            BorderRadius.circular(selected ? AppRadius.lg : AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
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
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
