import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/inventory/data/datasources/inventory_remote_datasource.dart';

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late InventoryRemoteDataSource dataSource;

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
    dataSource = InventoryRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil katalog aset dari endpoint inventory/assets', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Katalog inventaris berhasil diambil.',
      'data': {
        'assets': [
          {
            'id': '81111111-1111-4111-8111-111111111101',
            'namaAset': 'Tenda Lipat 3x3',
            'kategori': 'Perlengkapan Acara',
            'kondisi': 'BAIK',
            'stokTotal': 6,
            'stokTersedia': 5,
            'stokDipinjam': 1,
            'isAvailable': true,
            'createdAt': '2026-12-01T08:00:00.000Z',
            'updatedAt': '2026-12-01T08:00:00.000Z',
          },
          {
            'id': '81111111-1111-4111-8111-111111111104',
            'namaAset': 'Mesin Pemotorn Rumput',
            'kategori': 'Peralatan Kerja',
            'kondisi': 'BAIK',
            'stokTotal': 1,
            'stokTersedia': 0,
            'stokDipinjam': 1,
            'isAvailable': false,
            'createdAt': '2026-12-01T08:00:00.000Z',
            'updatedAt': '2026-12-01T08:00:00.000Z',
          },
        ],
        'total': 2,
      },
    });

    final assets = await dataSource.getAssets();

    expect(adapter.requests.single.path, '/inventory/assets');
    expect(assets, hasLength(2));
    expect(assets.first.namaAset, 'Tenda Lipat 3x3');
    expect(assets.first.stokTersedia, 5);
    expect(assets.first.isAvailable, isTrue);
    expect(assets.last.isAvailable, isFalse);
  });

  test('mengambil katalog dengan filter kategori', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'assets': [],
        'total': 0,
      },
    });

    await dataSource.getAssets(kategori: 'Elektronik');

    expect(
      adapter.requests.single.path,
      '/inventory/assets',
    );
    expect(
      adapter.requests.single.queryParameters,
      {'kategori': 'Elektronik'},
    );
  });

  test('mengambil detail aset berdasarkan id', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Detail inventaris berhasil diambil.',
      'data': {
        'id': '81111111-1111-4111-8111-111111111101',
        'namaAset': 'Tenda Lipat 3x3',
        'kategori': 'Perlengkapan Acara',
        'kondisi': 'BAIK',
        'stokTotal': 6,
        'stokTersedia': 5,
        'stokDipinjam': 1,
        'isAvailable': true,
        'createdAt': '2026-12-01T08:00:00.000Z',
        'updatedAt': '2026-12-01T08:00:00.000Z',
      },
    });

    final item = await dataSource.getAsset(
      '81111111-1111-4111-8111-111111111101',
    );

    expect(
      adapter.requests.single.path,
      '/inventory/assets/81111111-1111-4111-8111-111111111101',
    );
    expect(item.namaAset, 'Tenda Lipat 3x3');
    expect(item.kategori, 'Perlengkapan Acara');
    expect(item.isAvailable, isTrue);
  });

  test('mengambil riwayat peminjaman dengan filter status', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'loans': [
          {
            'id': '82111111-1111-4111-8111-111111111101',
            'assetId': '81111111-1111-4111-8111-111111111101',
            'userId': '11111111-1111-4111-8111-111111111111',
            'jumlahPinjam': 1,
            'tanggalMulai': '2026-12-20',
            'tanggalSelesai': '2026-12-22',
            'durasi': 3,
            'status': 'DIAJUKAN',
            'statusLabel': 'Menunggu Persetujuan',
            'isFinal': false,
            'assetNama': 'Tenda Lipat 3x3',
            'assetKategori': 'Perlengkapan Acara',
            'namaPemohon': 'Budi Santoso (Demo)',
            'noHpPemohon': '081200000001',
            'blokRumah': 'A',
            'noRumah': '1',
            'createdAt': '2026-12-10T08:00:00.000Z',
            'updatedAt': '2026-12-10T08:00:00.000Z',
          },
        ],
        'total': 1,
      },
    });

    final loans = await dataSource.getLoans(status: 'DIAJUKAN');

    expect(adapter.requests.single.path, '/loans');
    expect(
      adapter.requests.single.queryParameters,
      {'status': 'DIAJUKAN'},
    );
    expect(loans.single.status, 'DIAJUKAN');
    expect(loans.single.isPending, isTrue);
    expect(loans.single.alamatPemohon, 'Blok A No. 1');
  });

  test('mengirim pengajuan peminjaman baru lewat POST', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Pengajuan peminjaman berhasil disimpan.',
      'data': {
        'loan': {
          'id': '82111111-1111-4111-8111-111111111102',
          'assetId': '81111111-1111-4111-8111-111111111101',
          'userId': '11111111-1111-4111-8111-111111111111',
          'jumlahPinjam': 2,
          'tanggalMulai': '2026-12-20',
          'tanggalSelesai': '2026-12-21',
          'durasi': 2,
          'status': 'DIAJUKAN',
          'statusLabel': 'Menunggu Persetujuan',
          'isFinal': false,
          'assetNama': 'Tenda Lipat 3x3',
          'assetKategori': 'Perlengkapan Acara',
          'namaPemohon': 'Budi Santoso (Demo)',
          'noHpPemohon': '081200000001',
          'blokRumah': 'A',
          'noRumah': '1',
          'createdAt': '2026-12-10T08:00:00.000Z',
          'updatedAt': '2026-12-10T08:00:00.000Z',
        },
      },
    });

    final loan = await dataSource.createLoan(
      assetId: '81111111-1111-4111-8111-111111111101',
      jumlahPinjam: 2,
      tanggalMulai: DateTime(2026, 12, 20),
      tanggalSelesai: DateTime(2026, 12, 21),
    );

    expect(adapter.requests.single.path, '/loans');
    expect(adapter.requests.single.method, 'POST');
    expect(_requestData(adapter.requests.single), {
      'assetId': '81111111-1111-4111-8111-111111111101',
      'jumlahPinjam': 2,
      'tanggalMulai': '2026-12-20',
      'tanggalSelesai': '2026-12-21',
    });
    expect(loan.status, 'DIAJUKAN');
  });

  test('mengubah status peminjaman lewat PATCH', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Status peminjaman berhasil diperbarui.',
      'data': {
        'loan': {
          'id': '82111111-1111-4111-8111-111111111101',
          'assetId': '81111111-1111-4111-8111-111111111101',
          'userId': '11111111-1111-4111-8111-111111111111',
          'jumlahPinjam': 1,
          'tanggalMulai': '2026-12-20',
          'tanggalSelesai': '2026-12-22',
          'durasi': 3,
          'status': 'DIKEMBALIKAN',
          'statusLabel': 'Dikembalikan',
          'isFinal': true,
          'assetNama': 'Tenda Lipat 3x3',
          'assetKategori': 'Perlengkapan Acara',
          'namaPemohon': 'Budi Santoso (Demo)',
          'noHpPemohon': '081200000001',
          'blokRumah': 'A',
          'noRumah': '1',
          'createdAt': '2026-12-10T08:00:00.000Z',
          'updatedAt': '2026-12-12T08:00:00.000Z',
        },
      },
    });

    final loan = await dataSource.updateLoanStatus(
      '82111111-1111-4111-8111-111111111101',
      'DIKEMBALIKAN',
    );

    expect(
      adapter.requests.single.path,
      '/loans/82111111-1111-4111-8111-111111111101/status',
    );
    expect(adapter.requests.single.method, 'PATCH');
    expect(_requestData(adapter.requests.single), {'status': 'DIKEMBALIKAN'});
    expect(loan.isFinal, isTrue);
  });

  test('menampilkan pesan server saat permintaan ditolak', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Hanya Ketua RT yang berwenang memproses peminjaman.',
    });

    expect(
      () => dataSource.getAssets(),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('Ketua RT'),
        ),
      ),
    );
  });

  test('menolak respons tanpa daftar aset', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getAssets(),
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
