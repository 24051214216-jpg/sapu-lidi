import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/app_notification.dart';
import '../models/app_notification_model.dart';

class NotificationRemoteDataSource {
  NotificationRemoteDataSource(this._dio);

  final Dio _dio;

  /// Daftar notifikasi milik pengguna yang sedang login.
  Future<List<AppNotification>> getNotifications({
    bool? unreadOnly,
    int? limit,
    int? offset,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.notifications,
      queryParameters: {
        if (unreadOnly == true) 'unreadOnly': 'true',
        if (limit != null) 'limit': limit,
        if (offset != null) 'offset': offset,
      },
    );

    final data = _readData(response.data);
    final notifications = data['notifications'];

    if (notifications is! List) {
      throw const FormatException('Daftar notifikasi tidak ditemukan.');
    }

    return notifications
        .whereType<Map>()
        .map(
          (item) => AppNotificationModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  /// Jumlah notifikasi yang belum dibaca dari server.
  Future<int> getUnreadCount() async {
    final response = await _dio.get(
      '${ApiEndpoints.notifications}/unread-count',
    );

    final data = _readData(response.data);
    final unreadCount = data['unreadCount'];

    if (unreadCount is! num) {
      throw const FormatException('Jumlah notifikasi tidak ditemukan.');
    }

    return unreadCount.toInt();
  }

  Future<AppNotification> markNotificationRead(String id) async {
    final response = await _dio.patch(
      '${ApiEndpoints.notifications}/$id/read',
    );

    final data = _readData(response.data);
    final notification = data['notification'];

    if (notification is! Map) {
      throw const FormatException(
        'Data notifikasi yang diperbarui tidak ditemukan.',
      );
    }

    return AppNotificationModel.fromJson(
      Map<String, dynamic>.from(notification),
    );
  }

  Future<int> markAllNotificationsRead() async {
    final response = await _dio.patch(
      '${ApiEndpoints.notifications}/read-all',
    );

    final data = _readData(response.data);
    final updatedCount = data['updatedCount'];

    if (updatedCount is! num) {
      throw const FormatException(
        'Jumlah notifikasi yang diperbarui tidak ditemukan.',
      );
    }

    return updatedCount.toInt();
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons notifikasi tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data notifikasi.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data notifikasi tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
