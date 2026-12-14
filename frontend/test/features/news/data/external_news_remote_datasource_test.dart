import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/news/data/datasources/external_news_remote_datasource.dart';

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late ExternalNewsRemoteDataSource dataSource;

  setUp(() {
    adapter = _FakeHttpClientAdapter();

    dio = Dio(
      BaseOptions(
        baseUrl: 'https://sapulidi.test/api/v1',
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.httpClientAdapter = adapter;
    dataSource = ExternalNewsRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil warta terkini dari endpoint news/external', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Warta terkini berhasil diambil.',
      'data': {
        'news': [
          {
            'id': '71111111-1111-4111-8111-111111111101',
            'sumber': 'Antara News',
            'sumberUrl': 'https://www.antaranews.com',
            'judul': 'Pemerintah Umumkan Program Baru',
            'ringkasan': 'Ringkasan berita nasional hari ini.',
            'gambarUrl': 'https://cdn.test/gambar.jpg',
            'tautan': 'https://www.antaranews.com/berita/1',
            'kategori': 'Nasional',
            'terbitPada': '2026-12-14T06:00:00.000Z',
            'diambilPada': '2026-12-14T06:30:00.000Z',
          },
        ],
        'total': 1,
        'sumberTersedia': [
          {
            'nama': 'Antara News',
            'situs': 'https://www.antaranews.com',
          },
          {
            'nama': 'CNN Indonesia',
            'situs': 'https://www.cnnindonesia.com',
          },
        ],
        'cache': {
          'diperbaruiPada': '2026-12-14T06:30:00.000Z',
          'segar': true,
          'disegarkan': false,
          'gagal': <dynamic>[],
        },
      },
    });

    final feed = await dataSource.getExternalNews();

    expect(adapter.requests.single.path, '/news/external');
    expect(feed.articles, hasLength(1));
    expect(feed.articles.first.sumber, 'Antara News');
    expect(feed.articles.first.judul, contains('Program Baru'));
    expect(feed.articles.first.ringkasan, isNotNull);
    expect(feed.sources.map((source) => source.nama), [
      'Antara News',
      'CNN Indonesia',
    ]);
    expect(feed.segar, isTrue);
    expect(feed.diperbaruiPada, DateTime.utc(2026, 12, 14, 6, 30));
  });

  test('mengirim filter sumber, pencarian, dan limit', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'news': <dynamic>[],
        'total': 0,
        'sumberTersedia': <dynamic>[],
        'cache': {'segar': false},
      },
    });

    final feed = await dataSource.getExternalNews(
      sumber: 'Tempo',
      q: 'pemilu',
      limit: 10,
    );

    final params = adapter.requests.single.queryParameters;
    expect(params['sumber'], 'Tempo');
    expect(params['q'], 'pemilu');
    expect(params['limit'], 10);
    expect(feed.articles, isEmpty);
    expect(feed.segar, isFalse);
  });

  test('menampilkan pesan server saat warta tidak tersedia', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Warta terkini belum tersedia.',
    });

    expect(
      () => dataSource.getExternalNews(),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('belum tersedia'),
        ),
      ),
    );
  });

  test('menolak respons tanpa daftar warta', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getExternalNews(),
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
