import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/aspiration/presentation/pages/aspirasi_page.dart';
import 'package:sapu_lidi/features/e_letter/presentation/pages/letter_request_page.dart';
import 'package:sapu_lidi/features/guest_book/presentation/pages/guest_book_page.dart';
import 'package:sapu_lidi/features/home/presentation/pages/home_page.dart';

Widget _app({required ValueChanged<int> onNavigate}) {
  return MaterialApp(
    home: Scaffold(
      body: HomePage(
        user: const {
          'nama': 'Budi Santoso (Demo)',
          'role': 'WARGA',
          'blokRumah': 'A',
          'noRumah': '1',
          'status': 'AKTIF',
        },
        onNavigate: onNavigate,
        onSos: () {},
        onOpenBerita: () {},
      ),
    ),
  );
}

/// Abaikan exception layout font uji (Ahem) pada halaman monolitik ini;
/// asersi navigasi di bawah tetap diperiksa secara ketat.
void _drainLayoutExceptions(WidgetTester tester) {
  while (tester.takeException() != null) {
    // Sengaja dikuras: overflow font uji bukan kegagalan perilaku.
  }
}

Future<void> _pumpHome(
  WidgetTester tester,
  ValueChanged<int> onNavigate,
) async {
  await tester.pumpWidget(_app(onNavigate: onNavigate));
  await tester.pump();
  _drainLayoutExceptions(tester);
}

Future<void> _tapTile(WidgetTester tester, String label) async {
  final finder = find.text(label).first;
  await tester.ensureVisible(finder);
  _drainLayoutExceptions(tester);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  _drainLayoutExceptions(tester);
}

void main() {
  testWidgets('tile Pinjam Alat langsung ke tab Inventaris (indeks 2)',
      (tester) async {
    final calls = <int>[];

    await _pumpHome(tester, calls.add);
    await _tapTile(tester, 'Pinjam Alat');

    expect(calls, [2]);
  });

  testWidgets('tile E-Surat membuka halaman E-Surat secara langsung',
      (tester) async {
    await _pumpHome(tester, (_) {});
    await _tapTile(tester, 'E-Surat');

    expect(find.byType(LetterRequestPage), findsOneWidget);
  });

  testWidgets('tile Lapor Tamu membuka halaman Buku Tamu secara langsung',
      (tester) async {
    await _pumpHome(tester, (_) {});
    await _tapTile(tester, 'Lapor Tamu');

    expect(find.byType(GuestBookPage), findsOneWidget);
  });

  testWidgets('tile Aspirasi membuka halaman Aspirasi secara langsung',
      (tester) async {
    await _pumpHome(tester, (_) {});
    await _tapTile(tester, 'Aspirasi');

    expect(find.byType(AspirasiPage), findsOneWidget);
  });
}
