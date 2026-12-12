import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/news/data/datasources/news_remote_datasource.dart';

Map<String, dynamic> _newsJson({
  String status = 'TERBIT',
  String judul = 'Jadwal Pengambilan Sampah Berubah',
}) {
  return {
    'id': '61111111-1111-4111-8111-111111111101',
    'authorId': '11111111-1111-4111-8111-111111111111',
    'judul': judul,
    'konten':
        'Mulai pekan depan, pengambilan sampah dilakukan pukul 06.00 WIB agar tidak menumpuk di depan rumah warga.',
    'kategori': 'Lingkungan',
    'gambarUrl': null,
    'status': status,
    'statusLabel': status == 'TERBIT' ? 'Terbit' : 'Menunggu Verifikasi',
    'isPublished': status == 'TERBIT',
    'namaPenulis': 'Budi Santoso (Demo)',
    'blokRumah': 'A',
    'noRumah': '1',
    'createdAt': '2026-12-06T08:00:00.000Z',
    'updatedAt': '2026-12-06T08:00:00.000Z',
  };
}

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late NewsRemoteDataSource dataSource;

  setUp(() {
    adapter = _FakeHttpClientAdapter();

    dio = Dio(
      BaseOptions(
        baseUrl: 'https://sapulidi.test/api/v1',
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.httpClientAdapter = adapter;
    dataSource = NewsRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil daftar berita dari endpoint news', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Daftar berita berhasil diambil.',
      'data': {
        'news': [
          _newsJson(),
          _newsJson(status: 'MENUNGGU', judul: 'Kabar Menunggu'),
        ],
        'total': 2,
      },
    });

    final articles = await dataSource.getNews();

    expect(adapter.requests.single.path, '/news');
    expect(articles, hasLength(2));
    expect(articles.first.judul, contains('Sampah'));
    expect(articles.first.isPublished, isTrue);
    expect(articles.last.isWaiting, isTrue);
    expect(articles.first.namaPenulis, 'Budi Santoso (Demo)');
  });

  test('mengirim filter kategori, cakupan, pencarian, dan status', () async {
    adapter.enqueue({
      'success': true,
      'data': {'news': [], 'total': 0},
    });

    await dataSource.getNews(
      kategori: 'Keamanan',
      cakupan: 'internal',
      q: 'portal',
      status: 'MENUNGGU',
      limit: 10,
    );

    final params = adapter.requests.single.queryParameters;
    expect(params['kategori'], 'Keamanan');
    expect(params['cakupan'], 'internal');
    expect(params['q'], 'portal');
    expect(params['status'], 'MENUNGGU');
    expect(params['limit'], 10);
  });

  test('kirim kabar mengirim judul, konten, dan kategori', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Berita berhasil disimpan.',
      'data': {'news': _newsJson(status: 'MENUNGGU')},
    });

    final article = await dataSource.createNews(
      judul: 'Undangan Syukuran Warga',
      konten: 'Warga diundang syukuran hari Sabtu pukul 09.00 di Balai RW.',
      kategori: 'Syukuran & Hajatan',
    );

    expect(adapter.requests.single.path, '/news');
    expect(adapter.requests.single.method, 'POST');
    expect(_requestData(adapter.requests.single), {
      'judul': 'Undangan Syukuran Warga',
      'konten': 'Warga diundang syukuran hari Sabtu pukul 09.00 di Balai RW.',
      'kategori': 'Syukuran & Hajatan',
    });
    expect(article.isWaiting, isTrue);
  });

  test('update status mengirim PATCH ke endpoint status', () async {
    adapter.enqueue({
      'success': true,
      'data': {'news': _newsJson()},
    });

    final article = await dataSource.updateNewsStatus(
      '61111111-1111-4111-8111-111111111101',
      'TERBIT',
    );

    expect(
      adapter.requests.single.path,
      '/news/61111111-1111-4111-8111-111111111101/status',
    );
    expect(adapter.requests.single.method, 'PATCH');
    expect(_requestData(adapter.requests.single), {'status': 'TERBIT'});
    expect(article.isPublished, isTrue);
  });

  test('hapus berita mengirim DELETE dan membaca respons', () async {
    adapter.enqueue({
      'success': true,
      'data': {'news': _newsJson()},
    });

    final article = await dataSource.deleteNews(
      '61111111-1111-4111-8111-111111111101',
    );

    expect(adapter.requests.single.method, 'DELETE');
    expect(article.id, '61111111-1111-4111-8111-111111111101');
  });

  test('menampilkan pesan server saat berita tidak ditemukan', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Berita tidak ditemukan.',
    });

    expect(
      () => dataSource.getNewsById('61111111-1111-4111-8111-111111111101'),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('tidak ditemukan'),
        ),
      ),
    );
  });

  test('menolak respons tanpa daftar berita', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getNews(),
      throwsA(isA<FormatException>()),
    );
  });
}

Map<String, dynamic> _requestData(RequestOptions options) {
  final data = options.data;

  if (data is Map) {
    return Map<String, dynamic>.from(data);
  }

  return <String, dynamic>{};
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
