import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/aspiration/presentation/pages/aspirasi_page.dart';

void main() {
  testWidgets('halaman Aspirasi tidak lagi memiliki bilah navigasi tiruan',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: AspirasiPage()),
    );
    await tester.pump();

    // Item "Komunitas" dengan callback kosong sudah dihapus bersama
    // bilah navigasi tiruan di bagian bawah halaman.
    expect(find.text('Komunitas'), findsNothing);
    expect(find.byIcon(Icons.forum_rounded), findsNothing);
  });
}
