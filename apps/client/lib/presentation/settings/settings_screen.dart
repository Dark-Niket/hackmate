import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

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
    final useDynamicColor = ref.watch(useDynamicColorProvider);
    final selectedPalette = ref.watch(themePaletteProvider);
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
        secondary: Icon(
          Symbols.terminal_rounded,
          color: colorScheme.onSurfaceVariant,
        ),
        title: Text('Developer mode', style: textTheme.titleMedium),
        subtitle: Text(
          'Git activity, dependencies, and reviews',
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
              Row(
                children: <Widget>[
                  Icon(
                    Symbols.public_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Timezone',
                          style: textTheme.titleMedium,
                        ),
                        Text(
                          'Format deadlines in this zone',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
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
          secondary: Icon(
            Symbols.notifications_active_rounded,
            color: colorScheme.onSurfaceVariant,
          ),
          title: Text(
            'Notifications',
            style: textTheme.titleMedium,
          ),
          subtitle: Text(
            'Milestones, reviews, and handoffs',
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
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (user != null) ...[
                    HackMateCard(
                      backgroundColor: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                            child: Text(
                              user.displayName.isNotEmpty
                                  ? user.displayName[0].toUpperCase()
                                  : 'H',
                              style: textTheme.headlineMedium?.copyWith(
                                color: colorScheme.onPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  user.displayName,
                                  style: textTheme.titleLarge?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.email,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onPrimaryContainer
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.tertiaryContainer,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                            ),
                            child: Text(
                              user.timezone,
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onTertiaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.xs,
                      bottom: AppSpacing.sm,
                    ),
                    child: Text(
                      'Appearance & theme',
                      style: textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  ExpressiveGroupedSection(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Symbols.palette_rounded,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        'Theme mode',
                                        style: textTheme.titleMedium,
                                      ),
                                      Text(
                                        'Switch between light, dark, or system.',
                                        style: textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: <Widget>[
                                ExpressiveTogglePill(
                                  label: 'Light',
                                  icon: Symbols.light_mode_rounded,
                                  selected: themeMode == ThemeMode.light,
                                  onTap: () => ref
                                      .read(themeModeProvider.notifier)
                                      .setThemeMode(ThemeMode.light),
                                ),
                                ExpressiveTogglePill(
                                  label: 'Dark',
                                  icon: Symbols.dark_mode_rounded,
                                  selected: themeMode == ThemeMode.dark,
                                  onTap: () => ref
                                      .read(themeModeProvider.notifier)
                                      .setThemeMode(ThemeMode.dark),
                                ),
                                ExpressiveTogglePill(
                                  label: 'System',
                                  icon: Symbols.brightness_auto_rounded,
                                  selected: themeMode == ThemeMode.system,
                                  onTap: () => ref
                                      .read(themeModeProvider.notifier)
                                      .setThemeMode(ThemeMode.system),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.xs,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              secondary: Icon(
                                Symbols.wallpaper_rounded,
                                color: colorScheme.primary,
                              ),
                              title: Text(
                                'Material You',
                                style: textTheme.titleMedium,
                              ),
                              subtitle: Text(
                                'Adapt colors to your wallpaper',
                                style: textTheme.bodySmall,
                              ),
                              value: useDynamicColor,
                              onChanged: (enabled) {
                                ref
                                    .read(useDynamicColorProvider.notifier)
                                    .setEnabled(enabled);
                              },
                            ),
                            if (!useDynamicColor) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Theme palette',
                                style: textTheme.titleSmall,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
                                children: [
                                  for (final palette in AppThemePalette.values)
                                    _PaletteChip(
                                      palette: palette,
                                      selected: palette == selectedPalette,
                                      onTap: () => ref
                                          .read(themePaletteProvider.notifier)
                                          .setPalette(palette),
                                    ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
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
                      'Workspace & preferences',
                      style: textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  ExpressiveGroupedSection(children: preferenceTiles),
                  const SizedBox(height: AppSpacing.xl),
                  HackMateCard(
                    backgroundColor: colorScheme.surfaceContainerHigh,
                    child: Row(
                      children: <Widget>[
                        ExpressiveIconBadge(
                          icon: Symbols.logout_rounded,
                          backgroundColor: colorScheme.errorContainer,
                          iconColor: colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Session', style: textTheme.titleMedium),
                              const SizedBox(height: 2),
                              Text(
                                user == null
                                    ? 'Not signed in'
                                    : 'Signed in as ${user.displayName}',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        FilledButton.tonalIcon(
                          onPressed: () => _confirmSignOut(context, ref),
                          icon: const Icon(Symbols.logout_rounded, size: 16),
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
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final cs = theme.colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xs,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  ExpressiveIconBadge(
                    icon: Symbols.logout_rounded,
                    backgroundColor: cs.errorContainer,
                    iconColor: cs.onErrorContainer,
                    size: 48,
                    iconSize: 24,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Sign out of HackMate?',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Your local session will be cleared and you will return to sign-in.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => Navigator.of(sheetContext).pop(false),
                      child: const Text('Stay signed in'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.error,
                        foregroundColor: cs.onError,
                      ),
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      child: const Text('Sign out'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (confirmed == true) {
      await ref.read(authUserProvider.notifier).signOut();
      if (context.mounted) {
        context.go('/sign-in');
      }
    }
  }
}

class _PaletteChip extends StatelessWidget {
  const _PaletteChip({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppThemePalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(
      selected ? AppRadius.full : AppRadius.md,
    );

    return Material(
      color: selected ? cs.primaryContainer : cs.surfaceContainerHighest,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: palette.seed,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                palette.label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected
                          ? cs.onPrimaryContainer
                          : cs.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
