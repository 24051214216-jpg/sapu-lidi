import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sapu_lidi/features/agenda/domain/entities/agenda.dart';
import 'package:sapu_lidi/features/attendance/domain/entities/attendance_record.dart';
import 'package:sapu_lidi/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:sapu_lidi/features/attendance/presentation/pages/attendance_camera_page.dart';
import 'package:sapu_lidi/features/emergency/domain/entities/emergency_coordinates.dart';

// PNG transparan 1x1 yang valid untuk pratinjau pengujian.
final Uint8List _tinyJpeg = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8Xw8AAwMCAO+ip1sAAAAASUVORK5CYII=',
);

AgendaEvent _ongoingEvent() {
  return AgendaEvent(
    id: '51111111-1111-4111-8111-111111111104',
    judul: 'Kerja Bakti Hari Ini (Demo)',
    deskripsi: 'Kegiatan demonstrasi yang sedang berlangsung.',
    lokasi: 'Lapangan RT 05',
    mulaiAt: DateTime(2026, 12, 12, 7),
    selesaiAt: DateTime(2026, 12, 12, 11),
    latitude: -6.1944,
    longitude: 106.8229,
    status: 'BERLANGSUNG',
    statusLabel: 'Berlangsung',
    isAttendanceOpen: true,
  );
}

AgendaEvent _upcomingEvent() {
  return AgendaEvent(
    id: '51111111-1111-4111-8111-111111111105',
    judul: 'Sosialisasi Program (Demo Tanpa Lokasi)',
    deskripsi: 'Kegiatan mendatang tanpa koordinat.',
    lokasi: 'Balai RW 08',
    mulaiAt: DateTime(2026, 12, 13, 9),
    selesaiAt: DateTime(2026, 12, 13, 11),
    status: 'AKAN_DATANG',
    statusLabel: 'Akan Datang',
  );
}

class _FakeAttendanceRepository implements AttendanceRepository {
  int submitCalls = 0;
  bool? lastIsMocked;
  Uint8List? lastPhotoBytes;
  Object? errorToThrow;

  @override
  Future<List<AttendanceRecord>> getAttendances({String? eventId}) async {
    return const [];
  }

  @override
  Future<AttendanceRecord> submitAttendance({
    required String eventId,
    required double latitude,
    required double longitude,
    required bool isMocked,
    required Uint8List photoBytes,
    required String photoFilename,
  }) async {
    submitCalls += 1;
    lastIsMocked = isMocked;
    lastPhotoBytes = photoBytes;

    final error = errorToThrow;
    if (error != null) throw error;

    return AttendanceRecord(
      id: '61111111-1111-4111-8111-111111111901',
      userId: '11111111-1111-4111-8111-111111111111',
      eventId: eventId,
      fotoSelfie: 'selfie-tersimpan.jpg',
      isMocked: isMocked,
      latitude: latitude,
      longitude: longitude,
      waktuAbsen: DateTime(2026, 12, 12, 8, 5),
      eventJudul: 'Kerja Bakti Hari Ini (Demo)',
      distanceMeters: 42,
    );
  }

  @override
  Future<Uint8List> getAttendancePhoto(String attendanceId) async {
    return _tinyJpeg;
  }
}

Future<XFile?> _fakeCamera() async {
  return XFile.fromData(_tinyJpeg, name: 'selfie.jpg', mimeType: 'image/jpeg');
}

Future<EmergencyCoordinates> _fakeGps({bool mocked = false}) async {
  return EmergencyCoordinates(
    latitude: -6.1944,
    longitude: 106.8229,
    isMocked: mocked,
    accuracyMeters: 12,
  );
}

Future<EmergencyCoordinates> _deniedGps() async {
  throw const LocationException(
    'Izin lokasi ditolak. Silakan izinkan akses lokasi.',
  );
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required AgendaEvent event,
  required _FakeAttendanceRepository repository,
  required LocationFetcher locationFetcher,
}) async {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: AttendanceCameraPage(
        event: event,
        user: const {'role': 'WARGA'},
        repository: repository,
        locationFetcher: locationFetcher,
        photoPicker: _fakeCamera,
      ),
    ),
  );
  await tester.pump();
}

Future<void> _tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

bool _buttonEnabled(WidgetTester tester, Finder textFinder) {
  final button = tester.widget<FilledButton>(
    find.ancestor(of: textFinder, matching: find.byType(FilledButton)).first,
  );
  return button.onPressed != null;
}

void main() {
  testWidgets('GPS ditolak menampilkan pesan dan tombol kirim nonaktif',
      (tester) async {
    final repository = _FakeAttendanceRepository();

    await _pumpPage(
      tester,
      event: _ongoingEvent(),
      repository: repository,
      locationFetcher: _deniedGps,
    );

    await _tapAndSettle(tester, find.text('Ambil Lokasi GPS'));

    expect(find.textContaining('Izin lokasi ditolak'), findsOneWidget);
    expect(
      _buttonEnabled(tester, find.text('Kirim Absensi')),
      isFalse,
    );
    expect(repository.submitCalls, 0);
  });

  testWidgets(
    'selfie + GPS mock terkirim sekali dan halaman sukses tampil',
    (tester) async {
      final repository = _FakeAttendanceRepository();

      await _pumpPage(
        tester,
        event: _ongoingEvent(),
        repository: repository,
        locationFetcher: () => _fakeGps(mocked: true),
      );

      await _tapAndSettle(
        tester,
        find.text('Ambil Selfie dengan Kamera'),
      );
      await _tapAndSettle(tester, find.text('Ambil Lokasi GPS'));

      expect(find.textContaining('mock GPS'), findsWidgets);
      expect(find.textContaining('akurasi'), findsOneWidget);

      await _tapAndSettle(tester, find.text('Kirim Absensi'));

      expect(repository.submitCalls, 1);
      expect(repository.lastIsMocked, isTrue);
      expect(repository.lastPhotoBytes, isNotEmpty);
      expect(find.text('Absensi berhasil dicatat'), findsOneWidget);
      expect(find.textContaining('Mock GPS'), findsWidgets);
    },
  );

  testWidgets('penolakan geofence 403 dari server ditampilkan sebagai error',
      (tester) async {
    final repository = _FakeAttendanceRepository()
      ..errorToThrow = DioException(
        requestOptions: RequestOptions(path: '/attendances'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/attendances'),
          statusCode: 403,
          data: const {
            'success': false,
            'message':
                'Lokasi kamu berada di luar radius kegiatan (100 meter).',
          },
        ),
        type: DioExceptionType.badResponse,
      );

    await _pumpPage(
      tester,
      event: _ongoingEvent(),
      repository: repository,
      locationFetcher: () => _fakeGps(),
    );

    await _tapAndSettle(tester, find.text('Ambil Selfie dengan Kamera'));
    await _tapAndSettle(tester, find.text('Ambil Lokasi GPS'));
    await _tapAndSettle(tester, find.text('Kirim Absensi'));

    expect(repository.submitCalls, 1);
    expect(
      find.textContaining('di luar radius kegiatan'),
      findsOneWidget,
    );
  });

  testWidgets('kegiatan belum berlangsung menonaktifkan tombol absensi',
      (tester) async {
    final repository = _FakeAttendanceRepository();

    await _pumpPage(
      tester,
      event: _upcomingEvent(),
      repository: repository,
      locationFetcher: () => _fakeGps(),
    );

    expect(
      find.textContaining('hanya dapat dilakukan saat kegiatan'),
      findsOneWidget,
    );

    // Tombol kamera/lokasi berada dalam Filled/OutlinedButton nonaktif.
    final cameraButton = tester.widget<FilledButton>(
      find
          .ancestor(
            of: find.text('Ambil Selfie dengan Kamera'),
            matching: find.byType(FilledButton),
          )
          .first,
    );
    expect(cameraButton.onPressed, isNull);
    expect(repository.submitCalls, 0);
  });
}
