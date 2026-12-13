import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/emergency/domain/entities/emergency_contact.dart';
import 'package:sapu_lidi/features/emergency/domain/entities/emergency_coordinates.dart';
import 'package:sapu_lidi/features/emergency/domain/entities/emergency_report.dart';
import 'package:sapu_lidi/features/emergency/domain/repositories/emergency_repository.dart';
import 'package:sapu_lidi/features/emergency/presentation/pages/sos_page.dart';

EmergencyReport _report({
  String status = 'MENUNGGU',
  String kategori = 'Pos Ronda',
}) {
  return EmergencyReport(
    id: '91111111-1111-4111-8111-111111111901',
    userId: '11111111-1111-4111-8111-111111111111',
    kategori: kategori,
    latitude: -7.335,
    longitude: 112.74,
    status: status,
    statusLabel: status == 'MENUNGGU' ? 'Menunggu' : 'Diproses',
    namaPelapor: 'Budi Santoso (Demo)',
    blokRumah: 'A',
    noRumah: '1',
    createdAt: DateTime(2026, 12, 12, 8, 0),
    updatedAt: DateTime(2026, 12, 12, 8, 0),
  );
}

class _FakeEmergencyRepository implements EmergencyRepository {
  int submitCalls = 0;
  final List<EmergencyReport> reports = [];

  @override
  Future<List<EmergencyContact>> getContacts() async {
    return const [
      EmergencyContact(
        id: 'petugas-1',
        nama: 'Petugas Keamanan (Demo)',
        noHp: '081200000011',
        role: 'PETUGAS_KEAMANAN',
        roleLabel: 'Petugas Keamanan',
      ),
      EmergencyContact(
        id: 'ketua-1',
        nama: 'Ketua RT (Demo)',
        noHp: '081200000010',
        role: 'KETUA_RT',
        roleLabel: 'Ketua RT',
      ),
    ];
  }

  @override
  Future<List<EmergencyReport>> getEmergencies({String? status}) async {
    if (status == null) return List.of(reports);
    return reports.where((report) => report.status == status).toList();
  }

  @override
  Future<EmergencyReport> submitEmergency({
    required String kategori,
    required double latitude,
    required double longitude,
  }) async {
    submitCalls += 1;
    final report = _report(kategori: kategori);
    reports.add(report);
    return report;
  }

  @override
  Future<EmergencyReport> updateEmergencyStatus(
    String sosId,
    String status,
  ) {
    throw UnimplementedError('Tidak dipakai pada pengujian ini.');
  }
}

Future<EmergencyCoordinates> _fakeGps() async {
  return const EmergencyCoordinates(latitude: -7.335, longitude: 112.74);
}

Future<EmergencyCoordinates> _deniedGps() async {
  throw const LocationException(
    'Izin lokasi ditolak. Silakan izinkan akses lokasi '
    'atau isi koordinat secara manual.',
  );
}

Widget _app(EmergencyRepository repository, LocationFetcher fetcher) {
  return MaterialApp(
    home: SosPage(
      user: const {'role': 'WARGA'},
      repository: repository,
      locationFetcher: fetcher,
    ),
  );
}

Future<void> _pumpPage(
  WidgetTester tester,
  EmergencyRepository repository,
  LocationFetcher fetcher,
) async {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_app(repository, fetcher));
  await tester.pump();
}

void main() {
  testWidgets('menampilkan kategori, lokasi, dan catatan batasan notifikasi',
      (tester) async {
    final repository = _FakeEmergencyRepository();

    await _pumpPage(tester, repository, _fakeGps);

    expect(find.text('Pos Ronda'), findsOneWidget);
    expect(find.text('Damkar & Warga'), findsOneWidget);
    // Muncul sebagai kategori dan sebagai kontak referensi.
    expect(find.text('Ambulans RW'), findsWidgets);
    expect(find.text('Tim Reaksi Bencana'), findsOneWidget);
    expect(find.text('Ambil Lokasi GPS'), findsOneWidget);
    expect(find.textContaining('belum memiliki push'), findsOneWidget);
  });

  testWidgets('GPS terisi mengisi koordinat latitude dan longitude',
      (tester) async {
    final repository = _FakeEmergencyRepository();

    await _pumpPage(tester, repository, _fakeGps);

    await tester.tap(find.text('Ambil Lokasi GPS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.widgetWithText(TextField, '-7.335000'), findsOneWidget);
    expect(find.widgetWithText(TextField, '112.740000'), findsOneWidget);
    expect(find.text('Sumber lokasi: GPS perangkat'), findsOneWidget);
  });

  testWidgets('GPS ditolak menampilkan pesan dan tetap bisa input manual',
      (tester) async {
    final repository = _FakeEmergencyRepository();

    await _pumpPage(tester, repository, _deniedGps);

    await tester.tap(find.text('Ambil Lokasi GPS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Izin lokasi ditolak'), findsOneWidget);
    expect(find.text('Latitude'), findsOneWidget);
    expect(find.text('Longitude'), findsOneWidget);
  });

  testWidgets(
    'tahan 3 detik lalu konfirmasi mengirim satu laporan dan membuka status',
    (tester) async {
      final repository = _FakeEmergencyRepository();

      await _pumpPage(tester, repository, _fakeGps);

      await tester.tap(find.text('Ambil Lokasi GPS'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final center = tester.getCenter(find.byIcon(Icons.sos_rounded));
      final gesture = await tester.startGesture(center);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Ya, kirim SOS'), findsOneWidget);

      await gesture.up();
      await tester.pump();

      await tester.tap(find.text('Ya, kirim SOS'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(repository.submitCalls, 1);
      expect(
          find.textContaining('Laporan tersimpan di server'), findsOneWidget);
      expect(find.text('MENUNGGU'), findsWidgets);
    },
  );

  testWidgets('kontak pengurus dari server tampil dan dapat dibuka', (
    tester,
  ) async {
    final repository = _FakeEmergencyRepository();

    await _pumpPage(tester, repository, _fakeGps);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Petugas Keamanan (Demo)'), findsOneWidget);
    expect(find.textContaining('081200000011'), findsWidgets);
    expect(find.text('Pos Kamling RT'), findsNothing);

    await tester.ensureVisible(find.text('Petugas Keamanan (Demo)'));
    await tester.tap(find.text('Petugas Keamanan (Demo)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Telepon'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
  });
}
