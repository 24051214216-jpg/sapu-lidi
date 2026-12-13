import 'package:sapu_lidi/features/notification/domain/entities/app_notification.dart';

/// Model JSON notifikasi dari API.
class AppNotificationModel {
  static AppNotification fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      judul: json['judul']?.toString() ?? '',
      pesan: json['pesan']?.toString() ?? '',
      isRead: json['isRead'] == true,
      createdAt: _toDateTime(json['createdAt']),
    );
  }

  static DateTime? _toDateTime(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
