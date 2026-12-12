import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/news/presentation/pages/berita_page.dart';

void main() {
  testWidgets('tombol kembali pada header Berita menutup halaman',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const BeritaPage(),
                    ),
                  );
                },
                child: const Text('Buka Berita'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Berita'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Berita & Pengumuman'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsWidgets);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Buka Berita'), findsOneWidget);
    expect(find.text('Berita & Pengumuman'), findsNothing);
  });

  testWidgets('lonceng menampilkan pesan jujur tanpa angka karangan',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: BeritaPage(),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.text('Notifikasi belum tersedia pada tahap ini.'),
      findsOneWidget,
    );
    expect(find.textContaining('pengumuman baru dari pengurus'), findsNothing);
  });

  testWidgets('avatar header menjalankan callback profil', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var opened = false;

    await tester.pumpWidget(
      MaterialApp(
        home: BeritaPage(
          onOpenProfile: () => opened = true,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.person_rounded));
    await tester.pump();

    expect(opened, isTrue);
  });

  testWidgets('tanpa route sebelumnya tombol kembali tidak ditampilkan',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: BeritaPage(),
      ),
    );
    await tester.pump();

    expect(find.text('Berita & Pengumuman'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });
}
