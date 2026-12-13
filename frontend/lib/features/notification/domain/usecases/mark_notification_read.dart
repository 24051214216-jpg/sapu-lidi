import '../entities/app_notification.dart';
import '../repositories/notification_repository.dart';

class MarkNotificationRead {
  const MarkNotificationRead(this._repository);

  final NotificationRepository _repository;

  Future<AppNotification> call(String id) {
    return _repository.markNotificationRead(id);
  }
}

class MarkAllNotificationsRead {
  const MarkAllNotificationsRead(this._repository);

  final NotificationRepository _repository;

  Future<int> call() {
    return _repository.markAllNotificationsRead();
  }
}
