import '../../domain/models/notification_item.dart';
import '../supabase_client.dart';

/// Supabase-backed repository for in-app notifications.
class SupabaseNotificationRepository {
  const SupabaseNotificationRepository();

  Future<List<NotificationItem>> fetchNotifications(String userId) async {
    final rows = await supabase
        .from('notifications')
        .select()
        .eq('recipient_id', userId)
        .order('created_at', ascending: false)
        .limit(50);

    return [
      for (final row in rows)
        NotificationItem(
          id: row['id'] as String,
          type: _parseType(row['type'] as String?),
          title: row['title'] as String? ?? '',
          body: row['body'] as String? ?? '',
          entityType: row['entity_type'] as String?,
          entityId: row['entity_id'] as String?,
          isRead: row['read_at'] != null,
          createdAt: _parseCreatedAt(row['created_at']),
        ),
    ];
  }

  static DateTime _parseCreatedAt(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toUtc() ?? DateTime.now().toUtc();
    }
    return DateTime.now().toUtc();
  }

  Future<void> markRead(String notificationId) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await supabase
        .from('notifications')
        .update({'read_at': nowIso}).eq('id', notificationId);
  }

  Future<void> markAllRead(String userId) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await supabase
        .from('notifications')
        .update({'read_at': nowIso})
        .eq('recipient_id', userId)
        .isFilter('read_at', null);
  }

  static NotificationType _parseType(String? type) {
    switch (type) {
      case 'deadline':
        return NotificationType.deadline;
      case 'review_requested':
        return NotificationType.reviewRequested;
      case 'handoff_unlocked':
        return NotificationType.handoffUnlocked;
      case 'changes_requested':
        return NotificationType.changesRequested;
      case 'git_activity':
        return NotificationType.gitActivity;
      default:
        return NotificationType.deadline;
    }
  }
}
