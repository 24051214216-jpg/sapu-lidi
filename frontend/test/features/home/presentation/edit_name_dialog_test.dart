import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sapu_lidi/features/home/presentation/pages/main_shell_page.dart';

Future<void> _pumpOpener(
  WidgetTester tester, {
  required EditNameSaver onSave,
  EditNameErrorBuilder? errorMessageBuilder,
  required void Function(bool? result) onClosed,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () {
                showDialog<bool>(
                  context: context,
                  builder: (_) => EditNameDialog(
                    initialName: 'Budi Lama',
                    onSave: onSave,
                    errorMessageBuilder: errorMessageBuilder,
                  ),
                ).then(onClosed);
              },
              child: const Text('Buka Dialog'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _openDialog(WidgetTester tester) async {
  await tester.tap(find.text('Buka Dialog'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Batal menutup dialog tanpa memanggil onSave', (tester) async {
    String? savedNama;
    bool? result;
    var closed = false;

    await _pumpOpener(
      tester,
      onSave: (nama) async => savedNama = nama,
      onClosed: (value) {
        result = value;
        closed = true;
      },
    );

    await _openDialog(tester);
    expect(find.text('Ubah Nama'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Nama Dibatalkan');
    await tester.tap(find.text('Batal'));
    await _pumpFrames(tester);

    expect(savedNama, isNull);
    expect(closed, isTrue);
    expect(result, isFalse);
    expect(find.text('Ubah Nama'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nama kurang dari 3 karakter ditolak di dialog', (tester) async {
    String? savedNama;

    await _pumpOpener(
      tester,
      onSave: (nama) async => savedNama = nama,
      onClosed: (_) {},
    );

    await _openDialog(tester);
    await tester.enterText(find.byType(TextField), 'Al');
    await tester.tap(find.text('Simpan'));
    await _pumpFrames(tester);

    expect(find.text('Nama minimal 3 karakter.'), findsOneWidget);
    expect(savedNama, isNull);
    expect(find.text('Ubah Nama'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await _pumpFrames(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('simpan berhasil menutup dialog dan meneruskan nama', (
    tester,
  ) async {
    String? savedNama;
    bool? result;
    var closed = false;

    await _pumpOpener(
      tester,
      onSave: (nama) async => savedNama = nama,
      onClosed: (value) {
        result = value;
        closed = true;
      },
    );

    await _openDialog(tester);
    await tester.enterText(find.byType(TextField), 'Budi Baru');
    await tester.tap(find.text('Simpan'));
    await _pumpFrames(tester);

    expect(savedNama, 'Budi Baru');
    expect(closed, isTrue);
    expect(result, isTrue);
    expect(find.text('Ubah Nama'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('error onSave tampil dan dialog dapat ditutup', (tester) async {
    var attempts = 0;

    await _pumpOpener(
      tester,
      onSave: (nama) async {
        attempts += 1;
        throw Exception('server sibuk');
      },
      errorMessageBuilder: (_) => 'Gagal menyimpan nama.',
      onClosed: (_) {},
    );

    await _openDialog(tester);
    await tester.enterText(find.byType(TextField), 'Budi Gagal');
    await tester.tap(find.text('Simpan'));
    await _pumpFrames(tester);

    expect(attempts, 1);
    expect(find.text('Gagal menyimpan nama.'), findsOneWidget);
    expect(find.text('Ubah Nama'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await _pumpFrames(tester);
    expect(find.text('Ubah Nama'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
