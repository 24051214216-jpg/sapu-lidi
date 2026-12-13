import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/notification/domain/entities/app_notification.dart';
import 'package:sapu_lidi/features/notification/domain/repositories/notification_repository.dart';
import 'package:sapu_lidi/features/notification/presentation/pages/notification_list_page.dart';

class _FakeNotificationRepository implements NotificationRepository {
  _FakeNotificationRepository(this._items);

  List<AppNotification> _items;
  final List<String> markedIds = [];
  int markAllCalls = 0;

  @override
  Future<List<AppNotification>> getNotifications({
    bool? unreadOnly,
    int? limit,
    int? offset,
  }) async {
    var result = List<AppNotification>.of(_items);
    if (unreadOnly == true) {
      result = result.where((n) => !n.isRead).toList();
    }
    return result;
  }

  @override
  Future<int> getUnreadCount() async {
    return _items.where((n) => !n.isRead).length;
  }

  @override
  Future<AppNotification> markNotificationRead(String id) async {
    markedIds.add(id);
    _items = [
      for (final item in _items)
        item.id == id ? item.copyWith(isRead: true) : item,
    ];
    return _items.firstWhere((n) => n.id == id);
  }

  @override
  Future<int> markAllNotificationsRead() async {
    markAllCalls += 1;
    final updated = _items.where((n) => !n.isRead).length;
    _items = [for (final item in _items) item.copyWith(isRead: true)];
    return updated;
  }
}

AppNotification _notification({
  required String id,
  required String judul,
  bool isRead = false,
}) {
  return AppNotification(
    id: id,
    userId: '11111111-1111-4111-8111-111111111111',
    judul: judul,
    pesan: 'Pesan untuk $judul.',
    isRead: isRead,
    createdAt: DateTime(2026, 12, 9, 8),
  );
}

Future<void> _pumpPage(
  WidgetTester tester,
  _FakeNotificationRepository repository,
) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: NotificationListPage(repository: repository),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('menampilkan notifikasi server dan menandai yang diketuk',
      (tester) async {
    final repository = _FakeNotificationRepository([
      _notification(
        id: '71111111-1111-4111-8111-111111111101',
        judul: 'Iuran November menunggu verifikasi',
      ),
      _notification(
        id: '71111111-1111-4111-8111-111111111102',
        judul: 'Agenda kerja bakti',
        isRead: true,
      ),
    ]);

    await _pumpPage(tester, repository);

    expect(find.text('Iuran November menunggu verifikasi'), findsOneWidget);
    expect(find.text('Agenda kerja bakti'), findsOneWidget);

    await tester.tap(find.text('Iuran November menunggu verifikasi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      repository.markedIds,
      ['71111111-1111-4111-8111-111111111101'],
    );
  });

  testWidgets('tombol tandai semua membaca seluruh notifikasi', (tester) async {
    final repository = _FakeNotificationRepository([
      _notification(
        id: '71111111-1111-4111-8111-111111111101',
        judul: 'Notifikasi Satu',
      ),
      _notification(
        id: '71111111-1111-4111-8111-111111111102',
        judul: 'Notifikasi Dua',
      ),
    ]);

    await _pumpPage(tester, repository);

    await tester.tap(find.byIcon(Icons.done_all_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.markAllCalls, 1);
    expect(repository.markedIds, isEmpty);
  });

  testWidgets('daftar kosong menampilkan empty state', (tester) async {
    final repository = _FakeNotificationRepository(const []);

    await _pumpPage(tester, repository);

    expect(find.text('Belum ada notifikasi'), findsOneWidget);
  });
}
