import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

class _NavDestination {
  const _NavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.path,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String path;
}

const List<_NavDestination> _simpleDestinations = [
  _NavDestination(
    label: 'Home',
    icon: Symbols.home_rounded,
    selectedIcon: Symbols.home_rounded,
    path: '/',
  ),
  _NavDestination(
    label: 'Hackathons',
    icon: Symbols.flag_rounded,
    selectedIcon: Symbols.flag_rounded,
    path: '/hackathons',
  ),
  _NavDestination(
    label: 'To-Do',
    icon: Symbols.check_box_rounded,
    selectedIcon: Symbols.check_box_rounded,
    path: '/tasks',
  ),
  _NavDestination(
    label: 'Team',
    icon: Symbols.group_rounded,
    selectedIcon: Symbols.group_rounded,
    path: '/team',
  ),
  _NavDestination(
    label: 'Notifications',
    icon: Symbols.notifications_rounded,
    selectedIcon: Symbols.notifications_rounded,
    path: '/notifications',
  ),
  _NavDestination(
    label: 'Settings',
    icon: Symbols.settings_rounded,
    selectedIcon: Symbols.settings_rounded,
    path: '/settings',
  ),
];

const List<_NavDestination> _allDestinations = [
  _NavDestination(
    label: 'Home',
    icon: Symbols.home_rounded,
    selectedIcon: Symbols.home_rounded,
    path: '/',
  ),
  _NavDestination(
    label: 'Hackathons',
    icon: Symbols.flag_rounded,
    selectedIcon: Symbols.flag_rounded,
    path: '/hackathons',
  ),
  _NavDestination(
    label: 'Tasks',
    icon: Symbols.check_box_rounded,
    selectedIcon: Symbols.check_box_rounded,
    path: '/tasks',
  ),
  _NavDestination(
    label: 'Calendar',
    icon: Symbols.calendar_today_rounded,
    selectedIcon: Symbols.calendar_today_rounded,
    path: '/calendar',
  ),
  _NavDestination(
    label: 'Team',
    icon: Symbols.group_rounded,
    selectedIcon: Symbols.group_rounded,
    path: '/team',
  ),
  _NavDestination(
    label: 'Git Activity',
    icon: Symbols.code_rounded,
    selectedIcon: Symbols.code_rounded,
    path: '/git',
  ),
  _NavDestination(
    label: 'Notifications',
    icon: Symbols.notifications_rounded,
    selectedIcon: Symbols.notifications_rounded,
    path: '/notifications',
  ),
  _NavDestination(
    label: 'Settings',
    icon: Symbols.settings_rounded,
    selectedIcon: Symbols.settings_rounded,
    path: '/settings',
  ),
];

/// Responsive application shell providing bottom navigation on mobile and a
/// persistent 240px sidebar on desktop (`>= AppBreakpoints.desktop`).
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.child,
    required this.location,
  });

  final Widget child;
  final String location;

  String _titleForLocation(String path, bool developerMode) {
    if (path == '/') return 'Home';
    if (path.startsWith('/hackathons')) return 'Hackathons';
    if (path.startsWith('/tasks')) return developerMode ? 'Tasks' : 'To-Do';
    if (path.startsWith('/calendar')) return 'Calendar';
    if (path.startsWith('/team')) return 'Team';
    if (path.startsWith('/git')) return 'Git Activity';
    if (path.startsWith('/notifications')) return 'Notifications';
    if (path.startsWith('/settings')) return 'Settings';
    return 'HackMate';
  }

  bool _isSelected(String destinationPath) {
    if (destinationPath == '/') {
      return location == '/';
    }
    return location == destinationPath ||
        location.startsWith('$destinationPath/');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= AppBreakpoints.desktop;
    final developerMode = ref.watch(developerModeProvider);

    if (isDesktop) {
      return _DesktopShell(
        location: location,
        isSelected: _isSelected,
        developerMode: developerMode,
        child: child,
      );
    }

    return _MobileShell(
      title: _titleForLocation(location, developerMode),
      location: location,
      isSelected: _isSelected,
      developerMode: developerMode,
      child: child,
    );
  }
}

class _DesktopShell extends ConsumerWidget {
  const _DesktopShell({
    required this.location,
    required this.isSelected,
    required this.developerMode,
    required this.child,
  });

  final String location;
  final bool Function(String path) isSelected;
  final bool developerMode;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final user = ref.watch(authUserProvider).valueOrNull;
    final unreadCount =
        ref.watch(notificationsProvider).where((n) => !n.isRead).length;
    final isDemo = ref.watch(isDemoSessionProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system && theme.brightness == Brightness.dark);

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 240,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              border: Border(
                right: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: Row(
                    children: [
                      const BrandMark(),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'HackMate',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (isDemo)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Text(
                            'Demo',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [
                      for (final dest in developerMode
                          ? _allDestinations
                          : _simpleDestinations)
                        _SidebarItem(
                          destination: dest,
                          selected: isSelected(dest.path),
                          badgeCount:
                              dest.path == '/notifications' ? unreadCount : 0,
                          onTap: () {
                            if (dest.path == '/notifications' ||
                                dest.path == '/settings') {
                              context.push(dest.path);
                            } else {
                              context.go(dest.path);
                            }
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          isDark ? 'Dark theme' : 'Light theme',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: isDark
                            ? 'Switch to light theme'
                            : 'Switch to dark theme',
                        icon: Icon(
                          isDark
                              ? Symbols.light_mode_rounded
                              : Symbols.dark_mode_rounded,
                          size: 20,
                        ),
                        onPressed: () {
                          ref.read(themeModeProvider.notifier).toggle();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: colorScheme.primaryContainer,
                        child: Text(
                          _initials(user?.displayName ?? 'U'),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              user?.displayName ?? 'Signed in',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge,
                            ),
                            Text(
                              user?.timezone ?? 'UTC',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sign out',
                        icon: const Icon(Symbols.logout_rounded, size: 18),
                        onPressed: () {
                          ref.read(authUserProvider.notifier).signOut();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.destination,
    required this.selected,
    required this.badgeCount,
    required this.onTap,
  });

  final _NavDestination destination;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected
            ? colorScheme.primaryContainer.withValues(alpha: 0.7)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 20,
                  color: selected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    destination.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimary,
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

class _MobileShell extends ConsumerWidget {
  const _MobileShell({
    required this.title,
    required this.location,
    required this.isSelected,
    required this.developerMode,
    required this.child,
  });

  final String title;
  final String location;
  final bool Function(String path) isSelected;
  final bool developerMode;
  final Widget child;

  int _selectedMobileIndex() {
    if (!developerMode) {
      if (isSelected('/')) return 0;
      if (isSelected('/hackathons')) return 1;
      if (isSelected('/tasks')) return 2;
      if (isSelected('/team')) return 3;
      return 0;
    }
    if (isSelected('/')) return 0;
    if (isSelected('/hackathons')) return 1;
    if (isSelected('/calendar')) return 2;
    if (isSelected('/tasks')) return 3;
    return 4; // More
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDemo = ref.watch(isDemoSessionProvider);
    final unreadCount =
        ref.watch(notificationsProvider).where((n) => !n.isRead).length;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(title),
            if (isDemo) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Demo workspace',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push('/notifications'),
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              child: const Icon(Symbols.notifications_rounded),
            ),
          ),
          if (!developerMode)
            IconButton(
              tooltip: 'Settings',
              onPressed: () => context.push('/settings'),
              icon: const Icon(Symbols.settings_rounded),
            ),
        ],
      ),
      body: child,
      bottomNavigationBar: developerMode
          ? NavigationBar(
              selectedIndex: _selectedMobileIndex(),
              onDestinationSelected: (index) {
                switch (index) {
                  case 0:
                    context.go('/');
                  case 1:
                    context.go('/hackathons');
                  case 2:
                    context.go('/calendar');
                  case 3:
                    context.go('/tasks');
                  case 4:
                    _showMoreSheet(context, ref, unreadCount);
                }
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Symbols.home_rounded),
                  selectedIcon: Icon(Symbols.home_rounded, fill: 1),
                  label: 'Home',
                ),
                const NavigationDestination(
                  icon: Icon(Symbols.flag_rounded),
                  selectedIcon: Icon(Symbols.flag_rounded, fill: 1),
                  label: 'Hackathons',
                ),
                const NavigationDestination(
                  icon: Icon(Symbols.calendar_today_rounded),
                  selectedIcon: Icon(Symbols.calendar_today_rounded, fill: 1),
                  label: 'Calendar',
                ),
                const NavigationDestination(
                  icon: Icon(Symbols.check_box_rounded),
                  selectedIcon: Icon(Symbols.check_box_rounded, fill: 1),
                  label: 'Tasks',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: unreadCount > 0,
                    child: const Icon(Symbols.more_horiz_rounded),
                  ),
                  label: 'More',
                ),
              ],
            )
          : NavigationBar(
              selectedIndex: _selectedMobileIndex(),
              onDestinationSelected: (index) {
                switch (index) {
                  case 0:
                    context.go('/');
                  case 1:
                    context.go('/hackathons');
                  case 2:
                    context.go('/tasks');
                  case 3:
                    context.go('/team');
                }
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Symbols.home_rounded),
                  selectedIcon: Icon(Symbols.home_rounded, fill: 1),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Symbols.flag_rounded),
                  selectedIcon: Icon(Symbols.flag_rounded, fill: 1),
                  label: 'Hackathons',
                ),
                NavigationDestination(
                  icon: Icon(Symbols.check_box_rounded),
                  selectedIcon: Icon(Symbols.check_box_rounded, fill: 1),
                  label: 'To-Do',
                ),
                NavigationDestination(
                  icon: Icon(Symbols.group_rounded),
                  selectedIcon: Icon(Symbols.group_rounded, fill: 1),
                  label: 'Team',
                ),
              ],
            ),
    );
  }

  void _showMoreSheet(
    BuildContext context,
    WidgetRef ref,
    int unreadCount,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final themeMode = ref.read(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system && theme.brightness == Brightness.dark);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Symbols.group_rounded),
                title: const Text('Team'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.go('/team');
                },
              ),
              ListTile(
                leading: const Icon(Symbols.code_rounded),
                title: const Text('Git Activity'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.go('/git');
                },
              ),
              ListTile(
                leading: const Icon(Symbols.notifications_rounded),
                title: const Text('Notifications'),
                trailing: unreadCount > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                        child: Text(
                          '$unreadCount',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onPrimary,
                          ),
                        ),
                      )
                    : null,
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.push('/notifications');
                },
              ),
              ListTile(
                leading: const Icon(Symbols.settings_rounded),
                title: const Text('Settings'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.push('/settings');
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                leading: Icon(
                  isDark
                      ? Symbols.light_mode_rounded
                      : Symbols.dark_mode_rounded,
                ),
                title: Text(
                  isDark ? 'Switch to light theme' : 'Switch to dark theme',
                ),
                onTap: () {
                  ref.read(themeModeProvider.notifier).toggle();
                  Navigator.pop(sheetContext);
                },
              ),
              ListTile(
                leading: Icon(Symbols.logout_rounded, color: colorScheme.error),
                title: Text(
                  'Sign out',
                  style: TextStyle(color: colorScheme.error),
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await ref.read(authUserProvider.notifier).signOut();
                  if (context.mounted) {
                    context.go('/sign-in');
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}
