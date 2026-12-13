import '../datasources/notification_remote_datasource.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._remoteDataSource);

  final NotificationRemoteDataSource _remoteDataSource;

  @override
  Future<List<AppNotification>> getNotifications({
    bool? unreadOnly,
    int? limit,
    int? offset,
  }) {
    return _remoteDataSource.getNotifications(
      unreadOnly: unreadOnly,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<int> getUnreadCount() {
    return _remoteDataSource.getUnreadCount();
  }

  @override
  Future<AppNotification> markNotificationRead(String id) {
    return _remoteDataSource.markNotificationRead(id);
  }

  @override
  Future<int> markAllNotificationsRead() {
    return _remoteDataSource.markAllNotificationsRead();
  }
}
