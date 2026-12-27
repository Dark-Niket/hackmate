import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:intl/intl.dart';

/// Full-screen notification inbox (outside ShellRoute for predictive back).
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    final colors = context.colors;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final sorted = List<NotificationItem>.from(notifications)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final unreadCount = sorted.where((item) => !item.isRead).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: TextButton.icon(
                onPressed: () =>
                    ref.read(notificationsProvider.notifier).markAllRead(),
                icon: const Icon(Icons.done_all, size: 18),
                label: const Text('Mark all read'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    unreadCount == 0
                        ? 'All caught up'
                        : '$unreadCount unread notification${unreadCount == 1 ? '' : 's'}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (sorted.isEmpty)
                    const EmptyState(
                      icon: Icons.notifications_none,
                      title: 'No notifications yet',
                      message:
                          'Deadline reminders, review requests, and handoff '
                          'updates will appear here.',
                    )
                  else
                    ExpressiveGroupedSection(
                      children: [
                        for (final item in sorted)
                          _NotificationRow(
                            item: item,
                            badgeInfo: _notificationBadge(item.type),
                            timeLabel: DateFormat('MMM d · HH:mm')
                                .format(item.createdAt.toLocal()),
                            colors: colors,
                            onTap: () {
                              if (!item.isRead) {
                                ref
                                    .read(notificationsProvider.notifier)
                                    .markRead(item.id);
                              }
                              _navigateToEntity(context, item);
                            },
                            onMarkRead: () => ref
                                .read(notificationsProvider.notifier)
                                .markRead(item.id),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToEntity(BuildContext context, NotificationItem item) {
    final entityType = item.entityType;
    final entityId = item.entityId;
    if (entityType == 'task' && entityId != null) {
      context.push('/tasks/$entityId');
      return;
    }
    if (entityType == 'hackathon' && entityId != null) {
      context.push('/hackathons/$entityId');
      return;
    }
    if (entityType == 'git' || item.type == NotificationType.gitActivity) {
      context.go('/git');
      return;
    }
  }

  ({String label, StatusTone tone, IconData icon}) _notificationBadge(
    NotificationType type,
  ) {
    return switch (type) {
      NotificationType.deadline => (
          label: 'Deadline',
          tone: StatusTone.warning,
          icon: Icons.schedule,
        ),
      NotificationType.reviewRequested => (
          label: 'Review requested',
          tone: StatusTone.primary,
          icon: Icons.rate_review_outlined,
        ),
      NotificationType.handoffUnlocked => (
          label: 'Handoff unlocked',
          tone: StatusTone.success,
          icon: Icons.lock_open,
        ),
      NotificationType.changesRequested => (
          label: 'Changes requested',
          tone: StatusTone.danger,
          icon: Icons.edit_note,
        ),
      NotificationType.gitActivity => (
          label: 'Git activity',
          tone: StatusTone.info,
          icon: Icons.code,
        ),
    };
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.item,
    required this.badgeInfo,
    required this.timeLabel,
    required this.colors,
    required this.onTap,
    required this.onMarkRead,
  });

  final NotificationItem item;
  final ({String label, StatusTone tone, IconData icon}) badgeInfo;
  final String timeLabel;
  final AppColorTokens colors;
  final VoidCallback onTap;
  final VoidCallback onMarkRead;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Container(
        color: item.isRead
            ? null
            : colorScheme.primaryContainer.withValues(alpha: 0.22),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Icon(
                item.isRead ? Icons.mark_email_read_outlined : Icons.circle,
                size: item.isRead ? 16 : 10,
                color: item.isRead ? colors.onSurfaceVariant : colors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      StatusBadge(
                        label: badgeInfo.label,
                        tone: badgeInfo.tone,
                        icon: badgeInfo.icon,
                      ),
                      const Spacer(),
                      Text(
                        timeLabel,
                        style: AppTypography.monoSm(colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    item.title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight:
                          item.isRead ? FontWeight.w500 : FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(item.body, style: textTheme.bodySmall),
                ],
              ),
            ),
            if (!item.isRead) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                tooltip: 'Mark as read',
                onPressed: onMarkRead,
                icon: const Icon(Icons.check, size: 18),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
