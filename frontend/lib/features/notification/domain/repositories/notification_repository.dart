import '../entities/app_notification.dart';

/// Kontrak akses data notifikasi milik pengguna yang sedang login.
abstract class NotificationRepository {
  Future<List<AppNotification>> getNotifications({
    bool? unreadOnly,
    int? limit,
    int? offset,
  });

  Future<int> getUnreadCount();

  Future<AppNotification> markNotificationRead(String id);

  Future<int> markAllNotificationsRead();
}
