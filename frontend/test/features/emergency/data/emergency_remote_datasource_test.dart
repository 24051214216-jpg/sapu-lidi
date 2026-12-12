import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/emergency/data/datasources/emergency_remote_datasource.dart';

Map<String, dynamic> _sosJson({String status = 'MENUNGGU'}) {
  return {
    'id': '91111111-1111-4111-8111-111111111901',
    'userId': '11111111-1111-4111-8111-111111111111',
    'kategori': 'Pos Ronda',
    'latitude': -7.335,
    'longitude': 112.74,
    'status': status,
    'statusLabel': status == 'MENUNGGU'
        ? 'Menunggu'
        : status == 'DIPROSES'
            ? 'Diproses'
            : 'Selesai',
    'isFinal': status == 'SELESAI',
    'namaPelapor': 'Budi Santoso (Demo)',
    'noHpPemohon': '081200000001',
    'blokRumah': 'A',
    'noRumah': '1',
    'createdAt': '2026-12-12T08:00:00.000Z',
    'updatedAt': '2026-12-12T08:05:00.000Z',
  };
}

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late EmergencyRemoteDataSource dataSource;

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
    dataSource = EmergencyRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil daftar laporan dari endpoint emergencies', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Daftar laporan SOS berhasil diambil.',
      'data': {
        'sosRequests': [_sosJson(), _sosJson(status: 'DIPROSES')],
        'total': 2,
      },
    });

    final reports = await dataSource.getEmergencies();

    expect(adapter.requests.single.path, '/emergencies');
    expect(reports, hasLength(2));
    expect(reports.first.kategori, 'Pos Ronda');
    expect(reports.first.isWaiting, isTrue);
    expect(reports.last.isProcessed, isTrue);
    expect(reports.first.latitude, -7.335);
    expect(reports.first.longitude, 112.74);
    expect(reports.first.namaPelapor, 'Budi Santoso (Demo)');
  });

  test('mengambil daftar dengan filter status', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'sosRequests': [_sosJson(status: 'SELESAI')],
        'total': 1,
      },
    });

    final reports = await dataSource.getEmergencies(status: 'SELESAI');

    expect(adapter.requests.single.queryParameters['status'], 'SELESAI');
    expect(reports.single.isDone, isTrue);
    expect(reports.single.isFinal, isTrue);
    expect(reports.single.nextStatus, isNull);
  });

  test('kirim laporan SOS mengirim kategori dan koordinat', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Laporan SOS berhasil disimpan.',
      'data': {'sosRequest': _sosJson()},
    });

    final report = await dataSource.createEmergency(
      kategori: 'Damkar & Warga',
      latitude: -7.335,
      longitude: 112.74,
    );

    expect(adapter.requests.single.path, '/emergencies');
    expect(adapter.requests.single.method, 'POST');
    expect(_requestData(adapter.requests.single), {
      'kategori': 'Damkar & Warga',
      'latitude': -7.335,
      'longitude': 112.74,
    });
    expect(report.status, 'MENUNGGU');
    expect(report.nextStatus, 'DIPROSES');
  });

  test('update status mengirim PATCH ke endpoint status', () async {
    adapter.enqueue({
      'success': true,
      'data': {'sosRequest': _sosJson(status: 'DIPROSES')},
    });

    final report = await dataSource.updateEmergencyStatus(
      '91111111-1111-4111-8111-111111111901',
      'DIPROSES',
    );

    expect(
      adapter.requests.single.path,
      '/emergencies/91111111-1111-4111-8111-111111111901/status',
    );
    expect(adapter.requests.single.method, 'PATCH');
    expect(_requestData(adapter.requests.single), {'status': 'DIPROSES'});
    expect(report.isProcessed, isTrue);
    expect(report.updatedAt, isNotNull);
  });

  test('menampilkan pesan server saat ditolak (403)', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Hanya peran KETUA_RT dan PETUGAS_KEAMANAN yang berwenang '
          'mengubah status laporan.',
    });

    expect(
      () => dataSource.updateEmergencyStatus('id-1', 'DIPROSES'),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('PETUGAS_KEAMANAN'),
        ),
      ),
    );
  });

  test('menampilkan pesan rate limit dari server (429)', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Terlalu banyak permintaan SOS. Silakan coba lagi nanti.',
    });

    expect(
      () => dataSource.createEmergency(
        kategori: 'Pos Ronda',
        latitude: -7.3,
        longitude: 112.7,
      ),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('Terlalu banyak'),
        ),
      ),
    );
  });

  test('menolak respons tanpa daftar laporan', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getEmergencies(),
      throwsA(isA<FormatException>()),
    );
  });

  test('menolak respons pembuatan tanpa sosRequest', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.createEmergency(
        kategori: 'Pos Ronda',
        latitude: -7.3,
        longitude: 112.7,
      ),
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
