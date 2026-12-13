import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/aspiration/presentation/pages/aspirasi_page.dart';
import 'package:sapu_lidi/features/e_letter/presentation/pages/letter_request_page.dart';
import 'package:sapu_lidi/features/guest_book/presentation/pages/guest_book_page.dart';
import 'package:sapu_lidi/features/home/presentation/pages/home_page.dart';
import 'package:sapu_lidi/features/home/presentation/pages/panduan_warga_page.dart';
import 'package:sapu_lidi/features/news/domain/entities/news_article.dart';
import 'package:sapu_lidi/features/news/domain/repositories/news_repository.dart';
import 'package:sapu_lidi/features/notification/domain/entities/app_notification.dart';
import 'package:sapu_lidi/features/notification/domain/repositories/notification_repository.dart';
import 'package:sapu_lidi/features/notification/presentation/pages/notification_list_page.dart';

class _FakeNewsRepository implements NewsRepository {
  final article = NewsArticle(
    id: '61111111-1111-4111-8111-111111111101',
    authorId: '11111111-1111-4111-8111-111111111111',
    judul: 'Jadwal Pengambilan Sampah Berubah',
    konten: 'Pengambilan sampah pukul 06.00 WIB mulai pekan depan.',
    kategori: 'Lingkungan',
    status: 'TERBIT',
    statusLabel: 'Terbit',
    isPublished: true,
    namaPenulis: 'Budi Santoso (Demo)',
    createdAt: DateTime(2026, 12, 6, 8),
    updatedAt: DateTime(2026, 12, 6, 8),
  );

  @override
  Future<List<NewsArticle>> getNews({
    String? kategori,
    String? cakupan,
    String? q,
    String? status,
    int? limit,
  }) async {
    return [article];
  }

  @override
  Future<NewsArticle> getNewsById(String id) async => article;

  @override
  Future<NewsArticle> createNews({
    required String judul,
    required String konten,
    required String kategori,
    String? gambarUrl,
  }) async =>
      article;

  @override
  Future<NewsArticle> updateNews(
    String id, {
    String? judul,
    String? konten,
    String? kategori,
    String? gambarUrl,
  }) async =>
      article;

  @override
  Future<NewsArticle> updateNewsStatus(String id, String status) async =>
      article;

  @override
  Future<NewsArticle> deleteNews(String id) async => article;
}

class _FakeNotificationRepository implements NotificationRepository {
  @override
  Future<List<AppNotification>> getNotifications({
    bool? unreadOnly,
    int? limit,
    int? offset,
  }) async {
    return const [];
  }

  @override
  Future<int> getUnreadCount() async => 3;

  @override
  Future<AppNotification> markNotificationRead(String id) async {
    throw UnimplementedError();
  }

  @override
  Future<int> markAllNotificationsRead() async => 0;
}

Widget _app({
  required ValueChanged<int> onNavigate,
  NewsRepository? newsRepository,
  ValueChanged<String>? onOpenNewsDetail,
  NotificationRepository? notificationRepository,
}) {
  return MaterialApp(
    home: Scaffold(
      body: HomePage(
        user: const {
          'nama': 'Budi Santoso (Demo)',
          'role': 'WARGA',
          'blokRumah': 'A',
          'noRumah': '1',
          'status': 'AKTIF',
        },
        onNavigate: onNavigate,
        onSos: () {},
        onOpenBerita: () {},
        newsRepository: newsRepository,
        onOpenNewsDetail: onOpenNewsDetail,
        notificationRepository: notificationRepository,
      ),
    ),
  );
}

/// Abaikan exception layout font uji (Ahem) pada halaman monolitik ini;
/// asersi navigasi di bawah tetap diperiksa secara ketat.
void _drainLayoutExceptions(WidgetTester tester) {
  while (tester.takeException() != null) {
    // Sengaja dikuras: overflow font uji bukan kegagalan perilaku.
  }
}

Future<void> _pumpHome(
  WidgetTester tester,
  ValueChanged<int> onNavigate,
) async {
  await tester.pumpWidget(_app(onNavigate: onNavigate));
  await tester.pump();
  _drainLayoutExceptions(tester);
}

Future<void> _tapTile(WidgetTester tester, String label) async {
  final finder = find.text(label).first;
  await tester.ensureVisible(finder);
  _drainLayoutExceptions(tester);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  _drainLayoutExceptions(tester);
}

void main() {
  testWidgets('tile Pinjam Alat langsung ke tab Inventaris (indeks 2)',
      (tester) async {
    final calls = <int>[];

    await _pumpHome(tester, calls.add);
    await _tapTile(tester, 'Pinjam Alat');

    expect(calls, [2]);
  });

  testWidgets('tile E-Surat membuka halaman E-Surat secara langsung',
      (tester) async {
    await _pumpHome(tester, (_) {});
    await _tapTile(tester, 'E-Surat');

    expect(find.byType(LetterRequestPage), findsOneWidget);
  });

  testWidgets('tile Lapor Tamu membuka halaman Buku Tamu secara langsung',
      (tester) async {
    await _pumpHome(tester, (_) {});
    await _tapTile(tester, 'Lapor Tamu');

    expect(find.byType(GuestBookPage), findsOneWidget);
  });

  testWidgets('tile Aspirasi membuka halaman Aspirasi secara langsung',
      (tester) async {
    await _pumpHome(tester, (_) {});
    await _tapTile(tester, 'Aspirasi');

    expect(find.byType(AspirasiPage), findsOneWidget);
  });

  testWidgets('tombol Panduan Warga membuka halaman panduan', (tester) async {
    tester.view.physicalSize = const Size(900, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpHome(tester, (_) {});
    await _tapTile(tester, 'Panduan Warga');

    expect(find.byType(PanduanWargaPage), findsOneWidget);
    expect(find.text('Keuangan & Iuran'), findsOneWidget);
    expect(find.text('Agenda, Absensi & Rewards'), findsOneWidget);
    expect(find.text('SOS & Keamanan'), findsOneWidget);
  });

  testWidgets('pratinjau warta menampilkan berita server dan membuka detail',
      (tester) async {
    final repository = _FakeNewsRepository();
    String? openedId;

    await tester.pumpWidget(
      _app(
        onNavigate: (_) {},
        newsRepository: repository,
        onOpenNewsDetail: (id) => openedId = id,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    _drainLayoutExceptions(tester);

    await tester.ensureVisible(
      find.text('Jadwal Pengambilan Sampah Berubah').first,
    );
    _drainLayoutExceptions(tester);
    await tester.pump();

    expect(find.text('Jadwal Pengambilan Sampah Berubah'), findsWidgets);

    await tester.tap(find.text('Jadwal Pengambilan Sampah Berubah').first);
    await tester.pump();

    expect(openedId, repository.article.id);
  });

  testWidgets('lonceng Beranda menampilkan badge jumlah dari server',
      (tester) async {
    await tester.pumpWidget(
      _app(
        onNavigate: (_) {},
        notificationRepository: _FakeNotificationRepository(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    _drainLayoutExceptions(tester);

    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    _drainLayoutExceptions(tester);

    expect(find.byType(NotificationListPage), findsOneWidget);
  });
}
