import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/widgets/widgets.dart';

const List<String> _commonTimezones = <String>[
  'Asia/Kolkata',
  'UTC',
  'America/New_York',
  'America/Los_Angeles',
  'Europe/London',
  'Europe/Berlin',
  'Asia/Singapore',
  'Asia/Tokyo',
];

/// Full-screen settings page (outside ShellRoute for Android predictive back).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final developerMode = ref.watch(developerModeProvider);
    final user = ref.watch(authUserProvider).valueOrNull;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final preferenceTiles = <Widget>[
      SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        title: Text('Developer mode', style: textTheme.titleMedium),
        subtitle: Text(
          'Show Git activity, task dependencies, and formal review workflows.',
          style: textTheme.bodySmall,
        ),
        value: developerMode,
        onChanged: (enabled) {
          ref.read(developerModeProvider.notifier).setEnabled(enabled);
        },
      ),
      if (user != null) ...[
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Timezone & schedule', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Deadlines and calendar groups are formatted using this IANA timezone.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                value: _commonTimezones.contains(user.timezone)
                    ? user.timezone
                    : _commonTimezones.first,
                decoration: const InputDecoration(
                  labelText: 'Preferred timezone',
                ),
                items: _commonTimezones
                    .map(
                      (tz) => DropdownMenuItem<String>(
                        value: tz,
                        child: Text(tz),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  ref.read(authUserProvider.notifier).updateProfile(
                        user.copyWith(timezone: value),
                      );
                },
              ),
            ],
          ),
        ),
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          title: Text(
            'Deadline & review notifications',
            style: textTheme.titleMedium,
          ),
          subtitle: Text(
            'Receive reminders for upcoming milestones, review requests, and unlocked handoffs.',
            style: textTheme.bodySmall,
          ),
          value: user.notificationsEnabled,
          onChanged: (enabled) {
            ref.read(authUserProvider.notifier).updateProfile(
                  user.copyWith(notificationsEnabled: enabled),
                );
          },
        ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  HackMateCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Appearance', style: textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Choose how HackMate renders on this device.',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SegmentedButton<ThemeMode>(
                          segments: const <ButtonSegment<ThemeMode>>[
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_outlined, size: 16),
                              label: Text('Light'),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_outlined, size: 16),
                              label: Text('Dark'),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              icon: Icon(
                                Icons.brightness_auto_outlined,
                                size: 16,
                              ),
                              label: Text('System'),
                            ),
                          ],
                          selected: <ThemeMode>{themeMode},
                          onSelectionChanged: (selection) {
                            if (selection.isNotEmpty) {
                              ref
                                  .read(themeModeProvider.notifier)
                                  .setThemeMode(selection.first);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.xs,
                      bottom: AppSpacing.sm,
                    ),
                    child: Text(
                      'WORKSPACE & PREFERENCES',
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  ExpressiveGroupedSection(children: preferenceTiles),
                  const SizedBox(height: AppSpacing.xl),
                  HackMateCard(
                    backgroundColor: colorScheme.surfaceContainerHigh,
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Session', style: textTheme.titleMedium),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                user == null
                                    ? 'Not signed in'
                                    : 'Signed in as ${user.displayName} (${user.email})',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        FilledButton.tonalIcon(
                          onPressed: () => _confirmSignOut(context, ref),
                          icon: const Icon(Icons.logout, size: 16),
                          label: const Text('Sign out'),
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
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign out of HackMate?'),
          content: const Text(
            'You will be returned to the sign-in screen.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      ref.read(authUserProvider.notifier).signOut();
      if (context.mounted) {
        context.go('/sign-in');
      }
    }
  }
}
