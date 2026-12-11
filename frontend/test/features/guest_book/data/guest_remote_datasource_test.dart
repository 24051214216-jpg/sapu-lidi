import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/guest_book/data/datasources/guest_remote_datasource.dart';

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late GuestRemoteDataSource dataSource;

  setUp(() {
    adapter = _FakeHttpClientAdapter();

    dio = Dio(
      BaseOptions(
        baseUrl: 'https://sapulidi.test/api/v1',
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.httpClientAdapter = adapter;
    dataSource = GuestRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil daftar tamu dari endpoint guests', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Daftar tamu berhasil diambil.',
      'data': {
        'guests': [
          {
            'id': 'guest-1',
            'userId': 'user-1',
            'namaTamu': 'Siti Rahmawati',
            'nikTamuMasked': '3174********0001',
            'hubungan': 'Keluarga / Kerabat Kandung',
            'tglMulai': '2026-12-10',
            'tglSelesai': '2026-12-13',
            'status': 'MENGINAP',
            'statusLabel': 'Menginap',
            'isActive': true,
            'durasi': 3,
            'namaPelapor': 'Budi Santoso (Demo)',
            'blokRumah': 'A',
            'noRumah': '1',
            'createdAt': '2026-12-10T08:00:00.000Z',
          },
        ],
        'total': 1,
      },
    });

    final guests = await dataSource.getGuests();

    expect(adapter.requests.single.path, '/guests');
    expect(guests, hasLength(1));
    expect(guests.single.namaTamu, 'Siti Rahmawati');
    expect(guests.single.isActive, isTrue);
    expect(guests.single.periode, '10 Des 2026 – 13 Des 2026');
    expect(guests.single.alamatPelapor, 'Blok A No. 1');
  });

  test('mengirim status sebagai query parameter bila diminta', () async {
    adapter.enqueue({
      'success': true,
      'data': {'guests': <dynamic>[], 'total': 0},
    });

    await dataSource.getGuests(status: 'SELESAI');

    expect(adapter.requests.single.path, '/guests');
    expect(adapter.requests.single.queryParameters, {'status': 'SELESAI'});
  });

  test('mengirim laporan tamu dengan tanggal YYYY-MM-DD', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Laporan tamu berhasil disimpan.',
      'data': {
        'guest': {
          'id': 'guest-2',
          'userId': 'user-1',
          'namaTamu': 'Andi Wijaya',
          'nikTamuMasked': '3174********0002',
          'hubungan': 'Teman / Rekan Kerja',
          'tglMulai': '2026-12-20',
          'tglSelesai': '2026-12-21',
          'status': 'MENGINAP',
          'statusLabel': 'Menginap',
          'isActive': true,
          'durasi': 1,
        },
      },
    });

    final guest = await dataSource.createGuest(
      namaTamu: 'Andi Wijaya',
      nikTamu: '3174012345670002',
      hubungan: 'Teman / Rekan Kerja',
      tglMulai: DateTime(2026, 12, 20),
      tglSelesai: DateTime(2026, 12, 21),
    );

    expect(adapter.requests.single.path, '/guests');
    expect(adapter.requests.single.method, 'POST');
    expect(_requestData(adapter.requests.single), {
      'namaTamu': 'Andi Wijaya',
      'nikTamu': '3174012345670002',
      'hubungan': 'Teman / Rekan Kerja',
      'tglMulai': '2026-12-20',
      'tglSelesai': '2026-12-21',
    });
    expect(guest.namaTamu, 'Andi Wijaya');
  });

  test('menandai kunjungan selesai lewat endpoint checkout', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Kunjungan tamu ditandai selesai.',
      'data': {
        'guest': {
          'id': 'guest-1',
          'userId': 'user-1',
          'namaTamu': 'Siti Rahmawati',
          'nikTamuMasked': '3174********0001',
          'hubungan': 'Keluarga / Kerabat Kandung',
          'tglMulai': '2026-12-10',
          'tglSelesai': '2026-12-13',
          'status': 'SELESAI',
          'statusLabel': 'Selesai',
          'isActive': false,
          'durasi': 3,
        },
      },
    });

    final guest = await dataSource.checkoutGuest('guest-1');

    expect(adapter.requests.single.path, '/guests/guest-1/checkout');
    expect(adapter.requests.single.method, 'PATCH');
    expect(guest.status, 'SELESAI');
    expect(guest.isActive, isFalse);
  });

  test('menampilkan pesan server saat permintaan ditolak', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Kamu tidak berhak mengubah data tamu ini.',
    });

    expect(
      () => dataSource.checkoutGuest('guest-1'),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('tidak berhak'),
        ),
      ),
    );
  });

  test('menolak respons tanpa daftar tamu', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getGuests(),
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
