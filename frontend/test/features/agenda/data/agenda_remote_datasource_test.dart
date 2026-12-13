import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/agenda/data/datasources/agenda_remote_datasource.dart';

Map<String, dynamic> _eventJson({
  String status = 'AKAN_DATANG',
  bool withLocation = true,
  bool rewardsEligible = true,
  String judul = 'Kerja Bakti Bulanan',
}) {
  return {
    'id': '51111111-1111-4111-8111-111111111103',
    'judul': judul,
    'deskripsi': 'Kerja bakti rutin membersihkan saluran air dan area taman.',
    'lokasi': 'Lapangan RT 05',
    'mulaiAt': '2026-12-17T07:00:00.000Z',
    'selesaiAt': '2026-12-17T10:00:00.000Z',
    'latitude': withLocation ? -6.1944 : null,
    'longitude': withLocation ? 106.8229 : null,
    'hasLocation': withLocation,
    'status': status,
    'statusLabel': status == 'AKAN_DATANG'
        ? 'Akan Datang'
        : status == 'BERLANGSUNG'
            ? 'Berlangsung'
            : 'Selesai',
    'isAttendanceOpen': status == 'BERLANGSUNG' && withLocation,
    'rewardsEligible': rewardsEligible,
    'createdAt': '2026-12-01T08:00:00.000Z',
    'updatedAt': '2026-12-01T08:00:00.000Z',
  };
}

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late AgendaRemoteDataSource dataSource;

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
    dataSource = AgendaRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil daftar kegiatan dari endpoint events', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Daftar kegiatan berhasil diambil.',
      'data': {
        'events': [
          _eventJson(),
          _eventJson(
              status: 'BERLANGSUNG',
              rewardsEligible: false,
              judul: 'Kerja Bakti Hari Ini (Demo)'),
        ],
        'total': 2,
      },
    });

    final events = await dataSource.getEvents();

    expect(adapter.requests.single.path, '/events');
    expect(events, hasLength(2));
    expect(events.first.judul, 'Kerja Bakti Bulanan');
    expect(events.first.isUpcoming, isTrue);
    expect(events.first.hasLocation, isTrue);
    expect(events.first.rewardsEligible, isTrue);
    expect(events.last.rewardsEligible, isFalse);
    expect(events.last.isOngoing, isTrue);
    expect(events.last.isAttendanceOpen, isTrue);
  });

  test('mengirim filter status dan attendanceOpen sebagai query', () async {
    adapter.enqueue({
      'success': true,
      'data': {'events': [], 'total': 0},
    });

    await dataSource.getEvents(status: 'BERLANGSUNG', attendanceOpen: true);

    expect(adapter.requests.single.queryParameters['status'], 'BERLANGSUNG');
    expect(adapter.requests.single.queryParameters['attendanceOpen'], 'true');
  });

  test('kegiatan tanpa koordinat terbaca hasLocation false', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'events': [_eventJson(withLocation: false)],
        'total': 1,
      },
    });

    final events = await dataSource.getEvents();

    expect(events.single.hasLocation, isFalse);
    expect(events.single.latitude, isNull);
    expect(events.single.isAttendanceOpen, isFalse);
  });

  test('mengambil detail kegiatan berdasarkan id', () async {
    adapter.enqueue({
      'success': true,
      'data': {'event': _eventJson(status: 'SELESAI')},
    });

    final event = await dataSource.getEvent(
      '51111111-1111-4111-8111-111111111103',
    );

    expect(
      adapter.requests.single.path,
      '/events/51111111-1111-4111-8111-111111111103',
    );
    expect(event.isDone, isTrue);
    expect(event.statusLabel, 'Selesai');
  });

  test('menampilkan pesan server saat detail tidak ditemukan', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Kegiatan tidak ditemukan.',
    });

    expect(
      () => dataSource.getEvent('51111111-1111-4111-8111-111111111103'),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('tidak ditemukan'),
        ),
      ),
    );
  });

  test('menolak respons tanpa daftar kegiatan', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getEvents(),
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
