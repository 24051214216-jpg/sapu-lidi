import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/attendance/data/datasources/attendance_remote_datasource.dart';

Map<String, dynamic> _attendanceJson({bool isMocked = false}) {
  return {
    'id': '61111111-1111-4111-8111-111111111901',
    'userId': '11111111-1111-4111-8111-111111111111',
    'eventId': '51111111-1111-4111-8111-111111111104',
    'fotoSelfie': 'selfie-uji.jpg',
    'isMocked': isMocked,
    'latitude': -6.1944,
    'longitude': 106.8229,
    'waktuAbsen': '2026-12-12T08:05:00.000Z',
    'namaPeserta': 'Budi Santoso (Demo)',
    'blokRumah': 'A',
    'noRumah': '1',
    'eventJudul': 'Kerja Bakti Hari Ini (Demo)',
    'eventLokasi': 'Lapangan RT 05',
  };
}

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late AttendanceRemoteDataSource dataSource;

  setUp(() {
    adapter = _FakeHttpClientAdapter();

    dio = Dio(
      BaseOptions(
        baseUrl: 'https://sapulidi.test/api/v1',
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.httpClientAdapter = adapter;
    dataSource = AttendanceRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('mengambil daftar absensi dari endpoint attendances', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Daftar absensi berhasil diambil.',
      'data': {
        'attendances': [_attendanceJson(), _attendanceJson(isMocked: true)],
        'total': 2,
      },
    });

    final attendances = await dataSource.getAttendances();

    expect(adapter.requests.single.path, '/attendances');
    expect(attendances, hasLength(2));
    expect(attendances.first.eventJudul, contains('Kerja Bakti'));
    expect(attendances.first.isMocked, isFalse);
    expect(attendances.last.isMocked, isTrue);
    expect(attendances.first.waktuAbsen.year, 2026);
  });

  test('mengambil daftar dengan filter eventId', () async {
    adapter.enqueue({
      'success': true,
      'data': {'attendances': [], 'total': 0},
    });

    await dataSource.getAttendances(
      eventId: '51111111-1111-4111-8111-111111111104',
    );

    expect(
      adapter.requests.single.queryParameters['eventId'],
      '51111111-1111-4111-8111-111111111104',
    );
  });

  test('kirim absensi memakai multipart dengan field dan berkas foto',
      () async {
    adapter.enqueue({
      'success': true,
      'message': 'Absensi berhasil dicatat.',
      'data': {'attendance': _attendanceJson(isMocked: true)},
    });

    final photoBytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);

    final attendance = await dataSource.createAttendance(
      eventId: '51111111-1111-4111-8111-111111111104',
      latitude: -6.1944,
      longitude: 106.8229,
      isMocked: true,
      photoBytes: photoBytes,
      photoFilename: 'selfie.jpg',
    );

    final request = adapter.requests.single;
    expect(request.path, '/attendances');
    expect(request.method, 'POST');
    expect(request.data, isA<FormData>());

    final formData = request.data as FormData;
    final fields = Map<String, String>.fromEntries(formData.fields);

    expect(fields['eventId'], '51111111-1111-4111-8111-111111111104');
    expect(fields['latitude'], '-6.1944');
    expect(fields['longitude'], '106.8229');
    expect(fields['isMocked'], 'true');
    expect(formData.files, hasLength(1));
    expect(formData.files.single.key, 'foto');
    expect(formData.files.single.value.filename, 'selfie.jpg');

    expect(attendance.isMocked, isTrue);
    expect(attendance.fotoSelfie, 'selfie-uji.jpg');
  });

  test('flag isMocked false terkirim sebagai string false', () async {
    adapter.enqueue({
      'success': true,
      'data': {'attendance': _attendanceJson()},
    });

    await dataSource.createAttendance(
      eventId: '51111111-1111-4111-8111-111111111104',
      latitude: -6.1944,
      longitude: 106.8229,
      isMocked: false,
      photoBytes: Uint8List.fromList([1, 2, 3]),
      photoFilename: 'selfie.jpg',
    );

    final formData = adapter.requests.single.data as FormData;
    final fields = Map<String, String>.fromEntries(formData.fields);
    expect(fields['isMocked'], 'false');
  });

  test('mengambil foto melalui endpoint photo terautentikasi', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    final bytes = await dataSource.getAttendancePhoto(
      '61111111-1111-4111-8111-111111111901',
    );

    expect(
      adapter.requests.single.path,
      '/attendances/61111111-1111-4111-8111-111111111901/photo',
    );
    expect(bytes, isNotEmpty);
  });

  test('menampilkan pesan server saat absensi ditolak geofence', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Lokasi kamu berada di luar radius kegiatan (100 meter).',
    });

    expect(
      () => dataSource.createAttendance(
        eventId: '51111111-1111-4111-8111-111111111104',
        latitude: -7.0,
        longitude: 106.0,
        isMocked: false,
        photoBytes: Uint8List.fromList([1]),
        photoFilename: 'selfie.jpg',
      ),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('di luar radius'),
        ),
      ),
    );
  });

  test('menolak respons tanpa daftar absensi', () async {
    adapter.enqueue({
      'success': true,
      'data': <String, dynamic>{},
    });

    expect(
      () => dataSource.getAttendances(),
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
