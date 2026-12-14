import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/news/domain/entities/external_news_article.dart';
import 'package:sapu_lidi/features/news/domain/repositories/external_news_repository.dart';
import 'package:sapu_lidi/features/news/presentation/pages/warta_terkini_page.dart';

ExternalNewsArticle _article({
  String id = '71111111-1111-4111-8111-111111111101',
  String sumber = 'Antara News',
  String judul = 'Pemerintah Umumkan Program Baru',
}) {
  return ExternalNewsArticle(
    id: id,
    sumber: sumber,
    sumberUrl: 'https://www.antaranews.com',
    judul: judul,
    tautan: 'https://www.antaranews.com/berita/1',
    ringkasan: 'Ringkasan berita nasional hari ini.',
    terbitPada: DateTime(2026, 12, 14, 6),
  );
}

class _FakeExternalNewsRepository implements ExternalNewsRepository {
  _FakeExternalNewsRepository(this.feed, {this.error});

  final ExternalNewsFeed feed;
  final Object? error;
  Map<String, Object?> lastQuery = {};

  @override
  Future<ExternalNewsFeed> getExternalNews({
    String? sumber,
    String? q,
    int? limit,
  }) async {
    lastQuery = {
      'sumber': sumber,
      'q': q,
      'limit': limit,
    };

    if (error != null) throw error!;

    return feed;
  }
}

ExternalNewsFeed _feed({List<ExternalNewsArticle>? articles}) {
  return ExternalNewsFeed(
    articles: articles ?? [_article()],
    sources: const [
      ExternalNewsSource(
        nama: 'Antara News',
        situs: 'https://www.antaranews.com',
      ),
      ExternalNewsSource(
        nama: 'CNN Indonesia',
        situs: 'https://www.cnnindonesia.com',
      ),
    ],
    diperbaruiPada: DateTime(2026, 12, 14, 6, 30),
  );
}

Future<void> _pumpWarta(
  WidgetTester tester,
  ExternalNewsRepository repository,
) async {
  tester.view.physicalSize = const Size(900, 2200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: WartaTerkiniPage(repository: repository),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('menampilkan warta dari kanal RSS media', (tester) async {
    final repository = _FakeExternalNewsRepository(_feed());

    await _pumpWarta(tester, repository);

    expect(find.text('Warta Terkini'), findsOneWidget);
    expect(find.text('Pemerintah Umumkan Program Baru'), findsOneWidget);
    // Badge sumber pada kartu + teks placeholder gambar bermerek.
    expect(find.text('ANTARA NEWS'), findsNWidgets(2));
    expect(find.text('Baca di Antara News'), findsOneWidget);
  });

  testWidgets('hanya meminta lima warta teratas dan menawarkan situs media',
      (tester) async {
    final repository = _FakeExternalNewsRepository(_feed());

    await _pumpWarta(tester, repository);

    expect(repository.lastQuery['limit'], 5);
    expect(repository.lastQuery['sumber'], isNull);
    expect(repository.lastQuery['q'], isNull);
    expect(find.text('5 Warta Teratas'), findsOneWidget);
    expect(
      find.text('Berita lainnya di situs media'),
      findsOneWidget,
    );
    expect(find.text('www.cnnindonesia.com'), findsOneWidget);
  });

  testWidgets('menampilkan pesan saat warta gagal dimuat', (tester) async {
    final repository = _FakeExternalNewsRepository(
      _feed(),
      error: Exception('Jaringan mati.'),
    );

    await _pumpWarta(tester, repository);

    expect(
      find.text('Warta terkini belum dapat dimuat'),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('menampilkan keadaan kosong saat tidak ada warta',
      (tester) async {
    final repository = _FakeExternalNewsRepository(_feed(articles: []));

    await _pumpWarta(tester, repository);

    expect(find.text('Belum ada warta'), findsOneWidget);
  });
}
