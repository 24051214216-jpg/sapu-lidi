import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/news/domain/entities/news_article.dart';
import 'package:sapu_lidi/features/news/domain/repositories/news_repository.dart';
import 'package:sapu_lidi/features/news/presentation/pages/berita_page.dart';
import 'package:sapu_lidi/features/notification/presentation/pages/notification_list_page.dart';

NewsArticle _article({
  String id = '61111111-1111-4111-8111-111111111101',
  String judul = 'Jadwal Pengambilan Sampah Berubah',
  String konten =
      'Mulai pekan depan, pengambilan sampah dilakukan pukul 06.00 WIB.',
  String kategori = 'Lingkungan',
  String status = 'TERBIT',
}) {
  return NewsArticle(
    id: id,
    authorId: '11111111-1111-4111-8111-111111111111',
    judul: judul,
    konten: konten,
    kategori: kategori,
    status: status,
    statusLabel: status == 'TERBIT' ? 'Terbit' : 'Menunggu Verifikasi',
    isPublished: status == 'TERBIT',
    namaPenulis: 'Budi Santoso (Demo)',
    blokRumah: 'A',
    noRumah: '1',
    createdAt: DateTime(2026, 12, 6, 8),
    updatedAt: DateTime(2026, 12, 6, 8),
  );
}

class _FakeNewsRepository implements NewsRepository {
  _FakeNewsRepository(this._articles);

  List<NewsArticle> _articles;
  Map<String, Object?> lastQuery = {};
  String? lastCreatedTitle;
  final List<String> statusCalls = [];

  @override
  Future<List<NewsArticle>> getNews({
    String? kategori,
    String? cakupan,
    String? q,
    String? status,
    int? limit,
  }) async {
    lastQuery = {
      'kategori': kategori,
      'cakupan': cakupan,
      'q': q,
      'status': status,
    };

    var result = List<NewsArticle>.of(_articles);
    if (kategori != null) {
      result = result.where((a) => a.kategori == kategori).toList();
    }
    if (status != null) {
      result = result.where((a) => a.status == status).toList();
    }
    if (q != null && q.isNotEmpty) {
      result = result
          .where(
            (a) =>
                a.judul.toLowerCase().contains(q.toLowerCase()) ||
                a.konten.toLowerCase().contains(q.toLowerCase()),
          )
          .toList();
    }
    return result;
  }

  @override
  Future<NewsArticle> getNewsById(String id) async {
    return _articles.firstWhere((a) => a.id == id);
  }

  @override
  Future<NewsArticle> createNews({
    required String judul,
    required String konten,
    required String kategori,
    String? gambarUrl,
  }) async {
    lastCreatedTitle = judul;
    final article = _article(
      id: '61111111-1111-4111-8111-111111111199',
      judul: judul,
      konten: konten,
      kategori: kategori,
      status: 'MENUNGGU',
    );
    _articles = [article, ..._articles];
    return article;
  }

  @override
  Future<NewsArticle> updateNews(
    String id, {
    String? judul,
    String? konten,
    String? kategori,
    String? gambarUrl,
  }) async {
    return getNewsById(id);
  }

  @override
  Future<NewsArticle> updateNewsStatus(String id, String status) async {
    statusCalls.add('$id:$status');
    _articles = _articles
        .map(
          (a) => a.id == id
              ? _article(
                  id: a.id,
                  judul: a.judul,
                  konten: a.konten,
                  kategori: a.kategori,
                  status: status,
                )
              : a,
        )
        .toList();
    return getNewsById(id);
  }

  @override
  Future<NewsArticle> deleteNews(String id) async {
    final removed = await getNewsById(id);
    _articles = _articles.where((a) => a.id != id).toList();
    return removed;
  }
}

Future<void> _pumpBerita(
  WidgetTester tester, {
  required _FakeNewsRepository repository,
  Map<String, dynamic> user = const {},
  VoidCallback? onOpenProfile,
}) async {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: BeritaPage(
        repository: repository,
        user: user,
        onOpenProfile: onOpenProfile,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('daftar menampilkan berita dari server', (tester) async {
    final repository = _FakeNewsRepository([_article()]);

    await _pumpBerita(tester, repository: repository);

    expect(find.text('Jadwal Pengambilan Sampah Berubah'), findsWidgets);
    expect(
      repository.lastQuery['cakupan'],
      'internal',
    );
  });

  testWidgets('pencarian mengirim kata kunci ke repository server',
      (tester) async {
    final repository = _FakeNewsRepository([
      _article(),
      _article(
        id: '61111111-1111-4111-8111-111111111102',
        judul: 'Pos Ronda Gang 2-3 Diresmikan',
        kategori: 'Keamanan',
      ),
    ]);

    await _pumpBerita(tester, repository: repository);

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari warta warga, edaran RT, bansos...'),
      'sampah',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    expect(repository.lastQuery['q'], 'sampah');
  });

  testWidgets('ketuk kartu membuka detail berisi konten server',
      (tester) async {
    final repository = _FakeNewsRepository([_article()]);

    await _pumpBerita(tester, repository: repository);

    await tester.tap(find.text('Jadwal Pengambilan Sampah Berubah').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(
      find.textContaining('pengambilan sampah dilakukan'),
      findsWidgets,
    );
  });

  testWidgets('pengurus dapat menerbitkan kabar menunggu dari detail',
      (tester) async {
    final repository = _FakeNewsRepository([
      _article(status: 'MENUNGGU', kategori: 'Pengumuman'),
    ]);

    await _pumpBerita(
      tester,
      repository: repository,
      user: const {'role': 'KETUA_RT', 'id': 'ketua-1'},
    );

    await tester.tap(find.text('Jadwal Pengambilan Sampah Berubah').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Terbitkan'), findsOneWidget);

    await tester.tap(find.text('Terbitkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      repository.statusCalls,
      ['61111111-1111-4111-8111-111111111101:TERBIT'],
    );
  });

  testWidgets('tombol kembali pada header Berita menutup halaman',
      (tester) async {
    final repository = _FakeNewsRepository([_article()]);

    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BeritaPage(repository: repository),
                    ),
                  );
                },
                child: const Text('Buka Berita'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Berita'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Berita & Pengumuman'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Buka Berita'), findsOneWidget);
    expect(find.text('Berita & Pengumuman'), findsNothing);
  });

  testWidgets('lonceng membuka halaman Notifikasi', (tester) async {
    final repository = _FakeNewsRepository([_article()]);

    await _pumpBerita(tester, repository: repository);

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(NotificationListPage), findsOneWidget);
    expect(find.textContaining('pengumuman baru dari pengurus'), findsNothing);
  });

  testWidgets('avatar header menjalankan callback profil', (tester) async {
    final repository = _FakeNewsRepository([_article()]);
    var opened = false;

    await _pumpBerita(
      tester,
      repository: repository,
      onOpenProfile: () => opened = true,
    );

    await tester.tap(find.byIcon(Icons.person_rounded));
    await tester.pump();

    expect(opened, isTrue);
  });

  testWidgets('tanpa route sebelumnya tombol kembali tidak ditampilkan',
      (tester) async {
    final repository = _FakeNewsRepository([_article()]);

    await _pumpBerita(tester, repository: repository);

    expect(find.text('Berita & Pengumuman'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });
}
