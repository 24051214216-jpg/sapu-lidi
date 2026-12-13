import '../entities/app_notification.dart';
import '../repositories/notification_repository.dart';

class GetNotifications {
  const GetNotifications(this._repository);

  final NotificationRepository _repository;

  Future<List<AppNotification>> call({
    bool? unreadOnly,
    int? limit,
    int? offset,
  }) {
    return _repository.getNotifications(
      unreadOnly: unreadOnly,
      limit: limit,
      offset: offset,
    );
  }
}

class GetUnreadCount {
  const GetUnreadCount(this._repository);

  final NotificationRepository _repository;

  Future<int> call() {
    return _repository.getUnreadCount();
  }
}
