import '../../domain/models/notification_item.dart';
import 'mock_data.dart';

/// Contract for reading and updating in-app notifications.
abstract class NotificationRepository {
  List<NotificationItem> getNotifications();
}

/// Mock implementation backed by [MockData].
class MockNotificationRepository implements NotificationRepository {
  const MockNotificationRepository();

  @override
  List<NotificationItem> getNotifications() =>
      List.unmodifiable(MockData.notifications);
}
