import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/e_letter/data/datasources/letter_remote_datasource.dart';

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late LetterRemoteDataSource dataSource;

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
    dataSource = LetterRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil katalog jenis surat dari endpoint types', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Jenis surat berhasil diambil.',
      'data': {
        'types': [
          {
            'jenisSurat': 'Surat Pengantar RT',
            'deskripsi': 'Pengantar administrasi dan keperluan warga',
          },
          {
            'jenisSurat': 'Surat Keterangan Domisili',
            'deskripsi': 'Bukti tempat tinggal sementara',
          },
        ],
      },
    });

    final types = await dataSource.getLetterTypes();

    expect(adapter.requests.single.path, '/letters/types');
    expect(types, hasLength(2));
    expect(types.first.jenisSurat, 'Surat Pengantar RT');
  });

  test('mengambil riwayat pengajuan dengan filter status', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'letters': [
          {
            'id': '91111111-1111-4111-8111-111111111102',
            'kodePengajuan': 'ES-91111111',
            'userId': 'user-1',
            'jenisSurat': 'Surat Pengantar RT',
            'keperluan': 'Untuk administrasi sekolah anak.',
            'status': 'PENDING',
            'statusLabel': 'Menunggu Verifikasi',
            'isFinal': false,
            'namaPemohon': 'Budi Santoso (Demo)',
            'noHpPemohon': '081200000001',
            'blokRumah': 'A',
            'noRumah': '1',
            'createdAt': '2026-12-09T08:00:00.000Z',
            'updatedAt': '2026-12-09T08:00:00.000Z',
          },
        ],
        'total': 1,
      },
    });

    final letters = await dataSource.getLetters(status: 'PENDING');

    expect(adapter.requests.single.path, '/letters');
    expect(adapter.requests.single.queryParameters, {'status': 'PENDING'});
    expect(letters.single.kodePengajuan, 'ES-91111111');
    expect(letters.single.alamatPemohon, 'Blok A No. 1');
    expect(letters.single.isPending, isTrue);
  });

  test('mengirim pengajuan surat baru lewat POST', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Pengajuan surat berhasil disimpan.',
      'data': {
        'letter': {
          'id': '91111111-1111-4111-8111-111111111103',
          'kodePengajuan': 'ES-91111111',
          'userId': 'user-1',
          'jenisSurat': 'Surat Keterangan Domisili',
          'keperluan': 'Untuk membuka rekening bank.',
          'status': 'PENDING',
          'statusLabel': 'Menunggu Verifikasi',
          'isFinal': false,
          'createdAt': '2026-12-11T08:00:00.000Z',
          'updatedAt': '2026-12-11T08:00:00.000Z',
        },
      },
    });

    final letter = await dataSource.createLetter(
      jenisSurat: 'Surat Keterangan Domisili',
      keperluan: 'Untuk membuka rekening bank.',
    );

    expect(adapter.requests.single.path, '/letters');
    expect(adapter.requests.single.method, 'POST');
    expect(_requestData(adapter.requests.single), {
      'jenisSurat': 'Surat Keterangan Domisili',
      'keperluan': 'Untuk membuka rekening bank.',
    });
    expect(letter.status, 'PENDING');
  });

  test('mengambil detail pengajuan berdasarkan id', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'letter': {
          'id': '91111111-1111-4111-8111-111111111102',
          'kodePengajuan': 'ES-91111111',
          'userId': 'user-1',
          'jenisSurat': 'Surat Pengantar RT',
          'keperluan': 'Untuk administrasi sekolah anak.',
          'status': 'DIPROSES',
          'statusLabel': 'Sedang Diproses',
          'isFinal': false,
          'createdAt': '2026-12-09T08:00:00.000Z',
        },
      },
    });

    final letter = await dataSource.getLetterDetail(
      '91111111-1111-4111-8111-111111111102',
    );

    expect(
      adapter.requests.single.path,
      '/letters/91111111-1111-4111-8111-111111111102',
    );
    expect(letter.statusLabel, 'Sedang Diproses');
  });

  test('mengubah status pengajuan lewat PATCH', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Status pengajuan surat berhasil diperbarui.',
      'data': {
        'letter': {
          'id': '91111111-1111-4111-8111-111111111102',
          'kodePengajuan': 'ES-91111111',
          'userId': 'user-1',
          'jenisSurat': 'Surat Pengantar RT',
          'keperluan': 'Untuk administrasi sekolah anak.',
          'status': 'SELESAI',
          'statusLabel': 'Selesai',
          'isFinal': true,
          'createdAt': '2026-12-09T08:00:00.000Z',
        },
      },
    });

    final letter = await dataSource.updateLetterStatus(
      '91111111-1111-4111-8111-111111111102',
      'SELESAI',
    );

    expect(
      adapter.requests.single.path,
      '/letters/91111111-1111-4111-8111-111111111102/status',
    );
    expect(adapter.requests.single.method, 'PATCH');
    expect(_requestData(adapter.requests.single), {'status': 'SELESAI'});
    expect(letter.isFinal, isTrue);
  });

  test('menampilkan pesan server saat permintaan ditolak', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Hanya Ketua RT yang berwenang mengubah status pengajuan.',
    });

    expect(
      () => dataSource.updateLetterStatus('letter-1', 'DIPROSES'),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('Ketua RT'),
        ),
      ),
    );
  });

  test('menolak respons tanpa daftar pengajuan', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getLetters(),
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
