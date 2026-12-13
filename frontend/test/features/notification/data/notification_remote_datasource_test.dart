import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/notification/data/datasources/notification_remote_datasource.dart';

Map<String, dynamic> _notificationJson({bool isRead = false}) {
  return {
    'id': '71111111-1111-4111-8111-111111111101',
    'userId': '11111111-1111-4111-8111-111111111111',
    'judul': 'Iuran November menunggu verifikasi',
    'pesan':
        'Bukti transfer iuran November sudah diterima dan sedang diverifikasi bendahara.',
    'isRead': isRead,
    'createdAt': '2026-12-09T08:00:00.000Z',
  };
}

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late NotificationRemoteDataSource dataSource;

  setUp(() {
    adapter = _FakeHttpClientAdapter();

    dio = Dio(
      BaseOptions(
        baseUrl: 'https://sapulidi.test/api/v1',
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.httpClientAdapter = adapter;
    dataSource = NotificationRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil daftar notifikasi dari endpoint notifications', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Daftar notifikasi berhasil diambil.',
      'data': {
        'notifications': [_notificationJson(), _notificationJson(isRead: true)],
        'total': 2,
        'unreadCount': 1,
      },
    });

    final notifications = await dataSource.getNotifications();

    expect(adapter.requests.single.path, '/notifications');
    expect(notifications, hasLength(2));
    expect(notifications.first.isRead, isFalse);
    expect(notifications.last.isRead, isTrue);
    expect(notifications.first.judul, contains('Iuran November'));
  });

  test('mengirim parameter unreadOnly, limit, dan offset', () async {
    adapter.enqueue({
      'success': true,
      'data': {'notifications': [], 'total': 0, 'unreadCount': 0},
    });

    await dataSource.getNotifications(unreadOnly: true, limit: 10, offset: 20);

    final params = adapter.requests.single.queryParameters;
    expect(params['unreadOnly'], 'true');
    expect(params['limit'], 10);
    expect(params['offset'], 20);
  });

  test('mengambil jumlah belum dibaca sebagai bilangan bulat', () async {
    adapter.enqueue({
      'success': true,
      'data': {'unreadCount': 3},
    });

    final count = await dataSource.getUnreadCount();

    expect(
      adapter.requests.single.path,
      '/notifications/unread-count',
    );
    expect(count, 3);
  });

  test('tandai dibaca mengirim PATCH ke endpoint read', () async {
    adapter.enqueue({
      'success': true,
      'data': {'notification': _notificationJson(isRead: true)},
    });

    final notification = await dataSource.markNotificationRead(
      '71111111-1111-4111-8111-111111111101',
    );

    expect(adapter.requests.single.path,
        '/notifications/71111111-1111-4111-8111-111111111101/read');
    expect(adapter.requests.single.method, 'PATCH');
    expect(notification.isRead, isTrue);
  });

  test('tandai semua dibaca mengembalikan jumlah yang diperbarui', () async {
    adapter.enqueue({
      'success': true,
      'data': {'updatedCount': 4},
    });

    final updated = await dataSource.markAllNotificationsRead();

    expect(adapter.requests.single.path, '/notifications/read-all');
    expect(adapter.requests.single.method, 'PATCH');
    expect(updated, 4);
  });

  test('menampilkan pesan server saat notifikasi tidak ditemukan', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Notifikasi tidak ditemukan.',
    });

    expect(
      () => dataSource.markNotificationRead(
        '71111111-1111-4111-8111-111111111199',
      ),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('tidak ditemukan'),
        ),
      ),
    );
  });

  test('menolak respons tanpa daftar notifikasi', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getNotifications(),
      throwsA(isA<FormatException>()),
    );
  });
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final List<dynamic> _responses = [];

  void enqueue(dynamic response) {
    _responses.add(response);
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    if (_responses.isEmpty) {
      throw StateError('Tidak ada response tiruan yang disiapkan.');
    }

    return ResponseBody.fromString(
      jsonEncode(_responses.removeAt(0)),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
