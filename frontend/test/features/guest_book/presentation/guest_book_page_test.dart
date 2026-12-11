import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sapu_lidi/features/guest_book/domain/entities/guest_report.dart';
import 'package:sapu_lidi/features/guest_book/domain/repositories/guest_book_repository.dart';
import 'package:sapu_lidi/features/guest_book/presentation/pages/guest_book_page.dart';

GuestReport _guest({
  String id = 'guest-1',
  String namaTamu = 'Siti Rahmawati',
  bool isActive = true,
}) {
  return GuestReport(
    id: id,
    userId: 'user-1',
    namaTamu: namaTamu,
    nikTamuMasked: '3174********0001',
    hubungan: 'Keluarga / Kerabat Kandung',
    tglMulai: DateTime(2026, 12, 10),
    tglSelesai: DateTime(2026, 12, 13),
    status: isActive ? 'MENGINAP' : 'SELESAI',
    statusLabel: isActive ? 'Menginap' : 'Selesai',
    isActive: isActive,
    durasi: 3,
    namaPelapor: 'Budi Santoso (Demo)',
    blokRumah: 'A',
    noRumah: '1',
  );
}

class _FakeGuestRepository implements GuestBookRepository {
  _FakeGuestRepository({List<GuestReport>? guests, this.error})
      : _guests = guests ?? [];

  List<GuestReport> _guests;
  final Object? error;
  int checkoutCalls = 0;

  @override
  Future<List<GuestReport>> getGuestHistory({String? status}) async {
    if (error != null) throw error!;
    return List<GuestReport>.unmodifiable(_guests);
  }

  @override
  Future<GuestReport> submitGuestReport({
    required String namaTamu,
    required String nikTamu,
    required String hubungan,
    required DateTime tglMulai,
    required DateTime tglSelesai,
  }) async {
    final guest = _guest(namaTamu: namaTamu);
    _guests = [guest, ..._guests];
    return guest;
  }

  @override
  Future<GuestReport> checkoutGuest(String guestId) async {
    checkoutCalls += 1;
    _guests = _guests
        .map(
          (guest) => guest.id == guestId
              ? _guest(id: guest.id, namaTamu: guest.namaTamu, isActive: false)
              : guest,
        )
        .toList(growable: false);
    return _guests.firstWhere((guest) => guest.id == guestId);
  }
}

const _staffUser = {
  'id': 'petugas-1',
  'nama': 'Petugas Keamanan',
  'role': 'PETUGAS_KEAMANAN',
};

Widget _app(GuestBookRepository repository) {
  return MaterialApp(
    home: GuestBookPage(user: _staffUser, repository: repository),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('menampilkan laporan tamu dari repository', (tester) async {
    await tester.pumpWidget(
      _app(_FakeGuestRepository(guests: [_guest()])),
    );
    await _settle(tester);

    expect(find.text('Siti Rahmawati'), findsOneWidget);
    expect(find.text('MENGINAP'), findsOneWidget);
    expect(find.text('3174********0001'), findsOneWidget);
    expect(find.text('Tandai Selesai'), findsOneWidget);
    expect(find.text('Tuan rumah: Blok A No. 1'), findsOneWidget);
  });

  testWidgets('menampilkan empty state tanpa laporan tamu', (tester) async {
    await tester.pumpWidget(_app(_FakeGuestRepository()));
    await _settle(tester);

    expect(find.text('Belum ada laporan tamu'), findsOneWidget);
    expect(find.text('Tandai Selesai'), findsNothing);
  });

  testWidgets('menampilkan error state dan tombol coba lagi', (tester) async {
    await tester.pumpWidget(
      _app(_FakeGuestRepository(error: Exception('jaringan putus'))),
    );
    await _settle(tester);

    expect(find.text('Daftar tamu belum dapat dimuat'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('menandai kunjungan selesai lewat konfirmasi', (tester) async {
    final repository = _FakeGuestRepository(guests: [_guest()]);

    await tester.pumpWidget(_app(repository));
    await _settle(tester);

    await tester.tap(find.text('Tandai Selesai'));
    await _settle(tester);

    expect(find.text('Tandai Kunjungan Selesai?'), findsOneWidget);

    await tester.tap(find.text('Ya, Selesai'));
    await _settle(tester);

    expect(repository.checkoutCalls, 1);
    expect(find.text('SELESAI'), findsOneWidget);
    expect(find.text('Kunjungan selesai'), findsOneWidget);
  });

  testWidgets('petugas keamanan dapat memfilter kunjungan selesai', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        _FakeGuestRepository(
          guests: [
            _guest(id: 'guest-1', namaTamu: 'Siti Rahmawati'),
            _guest(id: 'guest-2', namaTamu: 'Andi Wijaya', isActive: false),
          ],
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('Siti Rahmawati'), findsOneWidget);
    expect(find.text('Andi Wijaya'), findsOneWidget);

    await tester.tap(find.text('Selesai (1)'));
    await _settle(tester);

    expect(find.text('Siti Rahmawati'), findsNothing);
    expect(find.text('Andi Wijaya'), findsOneWidget);
  });
}
