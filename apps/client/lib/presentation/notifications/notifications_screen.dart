import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';

/// Notification inbox with unread indicators, mark-as-read actions, and
/// deep-link navigation.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final sorted = List<NotificationItem>.from(notifications)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final unreadCount = sorted.where((item) => !item.isRead).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionHeader(
            title: 'Notifications',
            subtitle: unreadCount == 0
                ? 'All caught up'
                : '$unreadCount unread notification${unreadCount == 1 ? '' : 's'}',
            trailing: unreadCount > 0
                ? OutlinedButton.icon(
                    onPressed: () => ref
                        .read(notificationsProvider.notifier)
                        .markAllRead(),
                    icon: const Icon(Icons.done_all, size: 16),
                    label: const Text('Mark all read'),
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (sorted.isEmpty)
            const EmptyState(
              icon: Icons.notifications_none,
              title: 'No notifications yet',
              message:
                  'Deadline reminders, review requests, and handoff updates '
                  'will appear here.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sorted.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final item = sorted[index];
                final badgeInfo = _notificationBadge(item.type);
                final timeLabel = DateFormat('MMM d · HH:mm')
                    .format(item.createdAt.toLocal());

                return HackMateCard(
                  borderColor: item.isRead ? null : colors.primary,
                  onTap: () {
                    if (!item.isRead) {
                      ref
                          .read(notificationsProvider.notifier)
                          .markRead(item.id);
                    }
                    _navigateToEntity(context, item);
                  },
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Icon(
                          item.isRead
                              ? Icons.mark_email_read_outlined
                              : Icons.circle,
                          size: item.isRead ? 16 : 10,
                          color: item.isRead
                              ? colors.onSurfaceVariant
                              : colors.primary,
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
                                  style: AppTypography.monoSm(
                                    colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              item.title,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: item.isRead
                                    ? FontWeight.w500
                                    : FontWeight.w700,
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
                          onPressed: () => ref
                              .read(notificationsProvider.notifier)
                              .markRead(item.id),
                          icon: const Icon(Icons.check, size: 18),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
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
