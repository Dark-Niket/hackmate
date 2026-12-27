/// Categories for in-app notifications.
enum NotificationType {
  deadline,
  reviewRequested,
  handoffUnlocked,
  changesRequested,
  gitActivity,
}

/// An in-app notification item for the user's inbox.
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.entityType,
    this.entityId,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final String? entityType;
  final String? entityId;
  final bool isRead;
  final DateTime createdAt;

  /// Returns a copy of this [NotificationItem] with the given fields replaced.
  NotificationItem copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? body,
    String? entityType,
    String? entityId,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
