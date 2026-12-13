import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sapu_lidi/features/e_letter/data/datasources/letter_remote_datasource.dart';
import 'package:sapu_lidi/features/e_letter/domain/entities/letter_request.dart';
import 'package:sapu_lidi/features/e_letter/domain/entities/letter_type.dart';
import 'package:sapu_lidi/features/e_letter/domain/repositories/e_letter_repository.dart';
import 'package:sapu_lidi/features/e_letter/presentation/pages/letter_request_page.dart';

const _defaultTypes = [
  LetterType(
    jenisSurat: 'Surat Pengantar RT',
    deskripsi: 'Pengantar administrasi dan keperluan warga',
  ),
  LetterType(
    jenisSurat: 'Surat Keterangan Domisili',
    deskripsi: 'Bukti tempat tinggal sementara / buka rekening bank',
  ),
];

LetterRequest _letter({
  String id = '91111111-1111-4111-8111-111111111102',
  String status = 'PENDING',
  String namaPemohon = 'Budi Santoso (Demo)',
  bool hasOfficialPdf = false,
}) {
  const labels = {
    'PENDING': 'Menunggu Verifikasi',
    'DIPROSES': 'Sedang Diproses',
    'SELESAI': 'Selesai',
    'DITOLAK': 'Ditolak',
  };

  return LetterRequest(
    id: id,
    kodePengajuan: 'ES-${id.substring(0, 8).toUpperCase()}',
    userId: '11111111-1111-4111-8111-111111111111',
    jenisSurat: 'Surat Pengantar RT',
    keperluan: 'Untuk persyaratan administrasi sekolah anak.',
    status: status,
    statusLabel: labels[status] ?? status,
    isFinal: status == 'SELESAI' || status == 'DITOLAK',
    createdAt: DateTime(2026, 12, 9, 8),
    namaPemohon: namaPemohon,
    noHpPemohon: '081200000001',
    blokRumah: 'A',
    noRumah: '1',
    hasOfficialPdf: hasOfficialPdf,
  );
}

class _FakeLetterRepository implements ELetterRepository {
  _FakeLetterRepository({
    List<LetterType> types = _defaultTypes,
    List<LetterRequest>? letters,
    this.error,
  })  : _types = types,
        _letters = letters ?? [];

  final List<LetterType> _types;
  List<LetterRequest> _letters;
  final Object? error;
  int submitCalls = 0;
  int updateCalls = 0;

  @override
  Future<List<LetterType>> getLetterTypes() async {
    if (error != null) throw error!;
    return _types;
  }

  @override
  Future<List<LetterRequest>> getLetterHistory({String? status}) async {
    if (error != null) throw error!;
    return List<LetterRequest>.unmodifiable(_letters);
  }

  @override
  Future<LetterRequest> getLetterDetail(String letterId) async {
    return _letters.firstWhere((letter) => letter.id == letterId);
  }

  @override
  Future<LetterRequest> submitLetterRequest({
    required String jenisSurat,
    required String keperluan,
  }) async {
    submitCalls += 1;
    final letter = _letter(id: '91111111-1111-4111-8111-111111111199');
    _letters = [letter, ..._letters];
    return letter;
  }

  @override
  Future<LetterRequest> updateLetterStatus(
    String letterId,
    String status,
  ) async {
    updateCalls += 1;
    _letters = _letters
        .map(
          (letter) => letter.id == letterId
              ? _letter(
                  id: letter.id,
                  status: status,
                  namaPemohon: letter.namaPemohon ?? 'Budi Santoso (Demo)',
                )
              : letter,
        )
        .toList(growable: false);
    return _letters.firstWhere((letter) => letter.id == letterId);
  }
}

const _wargaUser = {
  'id': '11111111-1111-4111-8111-111111111111',
  'nama': 'Budi Santoso (Demo)',
  'noHp': '081200000001',
  'role': 'WARGA',
  'status': 'AKTIF',
  'blokRumah': 'A',
  'noRumah': '1',
};

Widget _app(Widget page) {
  return MaterialApp(home: page);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('menampilkan form dan kategori surat dari API', (tester) async {
    final repository = _FakeLetterRepository();

    await tester.pumpWidget(
      _app(LetterRequestPage(user: _wargaUser, repository: repository)),
    );
    await _settle(tester);

    expect(find.text('Data Permohonan Surat'), findsOneWidget);
    expect(find.text('Budi Santoso (Demo)'), findsOneWidget);
    expect(find.text('Surat Pengantar RT'), findsOneWidget);
    expect(find.text('Surat Keterangan Domisili'), findsOneWidget);
    expect(find.text('Mengikuti nomor akun terdaftar'), findsOneWidget);
    expect(find.text('Ajukan Surat Pengantar'), findsOneWidget);
  });

  testWidgets('mengirim pengajuan dan menampilkan dialog berhasil', (
    tester,
  ) async {
    final repository = _FakeLetterRepository();

    await tester.pumpWidget(
      _app(LetterRequestPage(user: _wargaUser, repository: repository)),
    );
    await _settle(tester);

    await tester.ensureVisible(find.text('Surat Pengantar RT'));
    await tester.pump();
    await tester.tap(find.text('Surat Pengantar RT'));

    await tester.ensureVisible(find.byType(TextFormField).first);
    await tester.pump();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Untuk persyaratan administrasi sekolah anak.',
    );

    await tester.tap(find.text('Ajukan Surat Pengantar'));
    await _settle(tester);

    expect(repository.submitCalls, 1);
    expect(find.text('Pengajuan Berhasil'), findsOneWidget);
    expect(find.textContaining('ES-91111111'), findsOneWidget);
  });

  testWidgets('menampilkan error katalog dan tombol coba lagi', (tester) async {
    await tester.pumpWidget(
      _app(
        LetterRequestPage(
          user: _wargaUser,
          repository: _FakeLetterRepository(error: Exception('jaringan putus')),
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('Jenis surat belum dapat dimuat'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('riwayat kosong menampilkan empty state', (tester) async {
    await tester.pumpWidget(
      _app(
        LetterHistoryPage(
          repository: _FakeLetterRepository(),
          viewerRole: 'WARGA',
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('Belum Ada Pengajuan'), findsOneWidget);
    expect(find.text('Ubah Status'), findsNothing);
  });

  testWidgets('Ketua RT melihat pengajuan warga dan tombol ubah status', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        LetterHistoryPage(
          repository: _FakeLetterRepository(
            letters: [
              _letter(),
              _letter(
                id: '91111111-1111-4111-8111-111111111101',
                status: 'SELESAI',
              ),
            ],
          ),
          viewerRole: 'KETUA_RT',
          isStaffView: true,
          title: 'Pengajuan E-Surat Warga',
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('Pengajuan E-Surat Warga'), findsOneWidget);
    expect(find.text('Budi Santoso (Demo) • Blok A No. 1'), findsNWidgets(2));
    expect(find.text('Ubah Status'), findsOneWidget);
  });

  testWidgets('Koordinator hanya memantau tanpa tombol ubah status', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        LetterHistoryPage(
          repository: _FakeLetterRepository(letters: [_letter()]),
          viewerRole: 'KOORDINATOR',
          isStaffView: true,
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('Ubah Status'), findsNothing);
    expect(
      find.textContaining('Perubahan status dilakukan Ketua RT'),
      findsOneWidget,
    );
  });

  testWidgets('Ketua RT dapat mengubah status pengajuan', (tester) async {
    final repository = _FakeLetterRepository(letters: [_letter()]);

    await tester.pumpWidget(
      _app(
        LetterHistoryPage(
          repository: repository,
          viewerRole: 'KETUA_RT',
          isStaffView: true,
        ),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('Ubah Status'));
    await _settle(tester);

    expect(find.text('Ubah Status Pengajuan'), findsOneWidget);

    await tester.tap(find.text('Sedang Diproses'));
    await _settle(tester);

    expect(repository.updateCalls, 1);
    expect(find.text('Sedang Diproses'), findsOneWidget);
    expect(find.text('Ubah Status'), findsOneWidget);
  });

  testWidgets('membuka detail pengajuan dari daftar', (tester) async {
    _useTallSurface(tester);

    await tester.pumpWidget(
      _app(
        LetterHistoryPage(
          repository: _FakeLetterRepository(letters: [_letter()]),
          viewerRole: 'WARGA',
        ),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('Surat Pengantar RT'));
    await _settle(tester);

    expect(find.text('Detail Pengajuan'), findsOneWidget);
    expect(find.text('Tahapan Pengajuan'), findsOneWidget);
    expect(find.text('Untuk persyaratan administrasi sekolah anak.'),
        findsOneWidget);
  });

  testWidgets('detail surat selesai menawarkan PDF resmi dan bukti', (
    tester,
  ) async {
    _useTallSurface(tester);

    final dataSource = _FakeLetterDataSource();

    await tester.pumpWidget(
      _app(
        LetterDetailPage(
          letter: _letter(status: 'SELESAI', hasOfficialPdf: true),
          viewerRole: 'WARGA',
          dataSource: dataSource,
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('Dokumen Surat'), findsOneWidget);
    expect(find.text('Unduh Surat Resmi (PDF + QR)'), findsOneWidget);
    expect(find.text('Unduh Bukti Pengajuan (PDF)'), findsOneWidget);

    await tester.ensureVisible(find.text('Unduh Surat Resmi (PDF + QR)'));
    await tester.tap(find.text('Unduh Surat Resmi (PDF + QR)'));
    await _settle(tester);

    expect(dataSource.officialDownloads, 1);
  });

  testWidgets('detail surat pending hanya menawarkan bukti pengajuan', (
    tester,
  ) async {
    _useTallSurface(tester);

    final dataSource = _FakeLetterDataSource();

    await tester.pumpWidget(
      _app(
        LetterDetailPage(
          letter: _letter(status: 'PENDING'),
          viewerRole: 'WARGA',
          dataSource: dataSource,
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('Unduh Surat Resmi (PDF + QR)'), findsNothing);
    expect(find.text('Unduh Bukti Pengajuan (PDF)'), findsOneWidget);

    await tester.ensureVisible(find.text('Unduh Bukti Pengajuan (PDF)'));
    await tester.tap(find.text('Unduh Bukti Pengajuan (PDF)'));
    await _settle(tester);

    expect(dataSource.receiptDownloads, 1);
  });
}

class _FakeLetterDataSource extends LetterRemoteDataSource {
  _FakeLetterDataSource() : super(Dio(BaseOptions()));

  int officialDownloads = 0;
  int receiptDownloads = 0;

  @override
  Future<Uint8List> downloadOfficialPdf(String letterId) async {
    officialDownloads += 1;
    return Uint8List.fromList('%PDF-resmi'.codeUnits);
  }

  @override
  Future<Uint8List> downloadReceiptPdf(String letterId) async {
    receiptDownloads += 1;
    return Uint8List.fromList('%PDF-bukti'.codeUnits);
  }
}
