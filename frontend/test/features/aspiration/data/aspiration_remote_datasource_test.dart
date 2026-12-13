import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/aspiration/data/datasources/aspiration_remote_datasource.dart';

Map<String, dynamic> _aspirationJson({
  String status = 'DIAJUKAN',
  bool viewerSupported = false,
}) {
  return {
    'id': '91111111-1111-4111-8111-111111111101',
    'userId': '11111111-1111-4111-8111-111111111111',
    'judul': 'Penambahan Titik Lampu Jalan LED',
    'isi': 'Gang 3 cukup gelap saat malam hari dan rawan bagi warga.',
    'kategori': 'Fasilitas Umum',
    'status': status,
    'statusLabel': status == 'DIAJUKAN'
        ? 'Ditinjau Pengurus'
        : status == 'DIPROSES'
            ? 'Sedang Dikerjakan'
            : 'Selesai Terealisasi',
    'gambarUrl': null,
    'gambarCaption': null,
    'tanggapan': null,
    'tanggapanOleh': null,
    'namaPengaju': 'Budi Santoso (Demo)',
    'blokRumah': 'A',
    'noRumah': '1',
    'supportCount': 2,
    'commentCount': 1,
    'viewerSupported': viewerSupported,
    'createdAt': '2026-12-10T08:00:00.000Z',
    'updatedAt': '2026-12-10T08:00:00.000Z',
  };
}

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late AspirationRemoteDataSource dataSource;

  setUp(() {
    adapter = _FakeHttpClientAdapter();

    dio = Dio(
      BaseOptions(
        baseUrl: 'https://sapulidi.test/api/v1',
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.httpClientAdapter = adapter;
    dataSource = AspirationRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil daftar aspirasi beserta statistik server', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Daftar aspirasi berhasil diambil.',
      'data': {
        'aspirations': [_aspirationJson(), _aspirationJson(status: 'SELESAI')],
        'total': 3,
        'counts': {'diusulkan': 3, 'diproses': 1, 'selesai': 1},
      },
    });

    final result = await dataSource.getAspirations();

    expect(adapter.requests.single.path, '/aspirations');
    expect(result.items, hasLength(2));
    expect(result.items.first.isWaiting, isTrue);
    expect(result.items.last.isDone, isTrue);
    expect(result.diusulkan, 3);
    expect(result.diproses, 1);
    expect(result.selesai, 1);
  });

  test('mengirim filter kategori, pencarian, dan mineOnly', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'aspirations': [],
        'total': 0,
        'counts': {'diusulkan': 0, 'diproses': 0, 'selesai': 0},
      },
    });

    await dataSource.getAspirations(
      kategori: 'Kebersihan',
      q: 'selokan',
      mineOnly: true,
    );

    final params = adapter.requests.single.queryParameters;
    expect(params['kategori'], 'Kebersihan');
    expect(params['q'], 'selokan');
    expect(params['mineOnly'], 'true');
  });

  test('detail aspirasi membaca komentar', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'aspiration': _aspirationJson(viewerSupported: true),
        'comments': [
          {
            'id': '93111111-1111-4111-8111-111111111101',
            'aspirationId': '91111111-1111-4111-8111-111111111101',
            'userId': '11111111-1111-4111-8111-111111111112',
            'isi': 'Usulan diterima dan dibahas.',
            'namaKomentator': 'Ketua RT (Demo)',
            'blokRumah': 'A',
            'noRumah': '2',
            'createdAt': '2026-12-11T08:00:00.000Z',
          },
        ],
      },
    });

    final detail = await dataSource.getAspirationDetail(
      '91111111-1111-4111-8111-111111111101',
    );

    expect(detail.aspiration.viewerSupported, isTrue);
    expect(detail.comments, hasLength(1));
    expect(detail.comments.first.namaKomentator, 'Ketua RT (Demo)');
  });

  test('ajukan aspirasi mengirim judul, isi, dan kategori', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Aspirasi berhasil diajukan.',
      'data': {'aspiration': _aspirationJson()},
    });

    final aspiration = await dataSource.createAspiration(
      judul: 'Penambahan Titik Lampu Jalan LED',
      isi: 'Gang 3 cukup gelap saat malam hari dan rawan bagi warga.',
      kategori: 'Fasilitas Umum',
    );

    expect(adapter.requests.single.path, '/aspirations');
    expect(adapter.requests.single.method, 'POST');
    expect(_requestData(adapter.requests.single), {
      'judul': 'Penambahan Titik Lampu Jalan LED',
      'isi': 'Gang 3 cukup gelap saat malam hari dan rawan bagi warga.',
      'kategori': 'Fasilitas Umum',
    });
    expect(aspiration.isWaiting, isTrue);
  });

  test('dukungan mengirim POST ke endpoint support', () async {
    adapter.enqueue({
      'success': true,
      'data': {'aspiration': _aspirationJson(viewerSupported: true)},
    });

    final aspiration = await dataSource.supportAspiration(
      '91111111-1111-4111-8111-111111111101',
    );

    expect(adapter.requests.single.path,
        '/aspirations/91111111-1111-4111-8111-111111111101/support');
    expect(adapter.requests.single.method, 'POST');
    expect(aspiration.viewerSupported, isTrue);
  });

  test('komentar mengirim POST dengan isi komentar', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'comment': {
          'id': '93111111-1111-4111-8111-111111111102',
          'aspirationId': '91111111-1111-4111-8111-111111111101',
          'userId': '11111111-1111-4111-8111-111111111111',
          'isi': 'Setuju dengan usulan ini.',
          'namaKomentator': 'Budi Santoso (Demo)',
          'blokRumah': 'A',
          'noRumah': '1',
          'createdAt': '2026-12-12T08:00:00.000Z',
        },
      },
    });

    final comment = await dataSource.addComment(
      '91111111-1111-4111-8111-111111111101',
      'Setuju dengan usulan ini.',
    );

    expect(adapter.requests.single.path,
        '/aspirations/91111111-1111-4111-8111-111111111101/comments');
    expect(_requestData(adapter.requests.single), {
      'isi': 'Setuju dengan usulan ini.',
    });
    expect(comment.isi, 'Setuju dengan usulan ini.');
  });

  test('ubah status mengirim PATCH beserta tanggapan', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'aspiration': _aspirationJson(status: 'DIPROSES'),
      },
    });

    final aspiration = await dataSource.updateAspirationStatus(
      '91111111-1111-4111-8111-111111111101',
      'DIPROSES',
      tanggapan: 'Usulan disetujui untuk pengecekan.',
    );

    expect(adapter.requests.single.path,
        '/aspirations/91111111-1111-4111-8111-111111111101/status');
    expect(adapter.requests.single.method, 'PATCH');
    expect(_requestData(adapter.requests.single), {
      'status': 'DIPROSES',
      'tanggapan': 'Usulan disetujui untuk pengecekan.',
    });
    expect(aspiration.isProcessed, isTrue);
  });

  test('menolak respons tanpa daftar aspirasi', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getAspirations(),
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
