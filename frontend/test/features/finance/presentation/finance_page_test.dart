import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/finance/data/datasources/finance_remote_datasource.dart';
import 'package:sapu_lidi/features/finance/data/models/finance_summary_model.dart';
import 'package:sapu_lidi/features/finance/presentation/pages/finance_page.dart';

final Uint8List _png1x1 = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakeFinanceDataSource extends FinanceRemoteDataSource {
  _FakeFinanceDataSource() : super(Dio(BaseOptions()));

  String? submittedInvoiceId;
  final List<String> verifyCalls = [];
  List<PendingPayment> pending = const [];

  static const _invoice = InvoiceSummary(
    id: '31111111-1111-4111-8111-111111111103',
    bulan: 12,
    tahun: 2026,
    periode: 'Desember 2026',
    totalTagihan: 150000,
    status: 'BELUM_BAYAR',
    statusLabel: 'Belum dibayar',
  );

  InvoiceSummary invoice = _invoice;

  CashAccountInfo cashAccount = const CashAccountInfo(
    bankName: 'Bank Demo Nusantara',
    accountNumber: '8000-0001',
    accountName: 'Kas RT 05 / RW 08 (Demo)',
    isDemo: true,
  );

  @override
  Future<FinanceSummary> getSummary() async {
    return FinanceSummary(
      kas: const CashSummary(
        saldo: 6905000,
        totalMasuk: 8250000,
        totalKeluar: 1345000,
      ),
      tagihanAktif: invoice,
      tagihan: [invoice],
      pembayaran: const [],
      rekeningKas: cashAccount,
    );
  }

  @override
  Future<PaymentSummary> submitPayment({
    required String invoiceId,
    required double jumlah,
    required Uint8List buktiBytes,
    required String buktiFilename,
  }) async {
    submittedInvoiceId = invoiceId;
    return PaymentSummary(
      id: 'payment-baru',
      invoiceId: invoiceId,
      periode: 'Desember 2026',
      jumlah: jumlah,
      status: 'PENDING',
      statusLabel: 'Menunggu verifikasi',
    );
  }

  @override
  Future<List<PendingPayment>> getPendingPayments() async {
    return pending;
  }

  @override
  Future<PaymentSummary> verifyPayment(
    String paymentId,
    String status,
  ) async {
    verifyCalls.add('$paymentId:$status');
    pending = const [];
    return PaymentSummary(
      id: paymentId,
      invoiceId: 'invoice-1',
      periode: 'November 2026',
      jumlah: 150000,
      status: status,
      statusLabel: status == 'DITERIMA' ? 'Diterima' : 'Ditolak',
    );
  }

  @override
  Future<Uint8List> getProofBytes(String paymentId) async {
    return _png1x1;
  }

  @override
  Future<List<FinanceContact>> getContacts() async {
    return const [
      FinanceContact(
        id: 'ketua-1',
        nama: 'Ketua RT (Demo)',
        noHp: '081200000010',
        role: 'KETUA_RT',
        roleLabel: 'Ketua RT',
      ),
    ];
  }
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required _FakeFinanceDataSource dataSource,
  required Map<String, dynamic> user,
}) async {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: FinancePage(
          user: user,
          dataSource: dataSource,
          buktiPicker: (source) async =>
              (bytes: _png1x1, filename: 'bukti-transfer.png'),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('warga dapat mengirim bukti transfer untuk tagihan aktif', (
    tester,
  ) async {
    final dataSource = _FakeFinanceDataSource();

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'user-1', 'role': 'WARGA', 'nama': 'Budi'},
    );

    expect(find.text('Desember 2026'), findsWidgets);

    await tester.ensureVisible(find.text('Upload Bukti Transfer Manual'));
    await tester.tap(find.text('Upload Bukti Transfer Manual'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Upload Bukti Transfer'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);

    await tester.tap(find.text('Galeri'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('bukti-transfer.png'), findsOneWidget);

    await tester.tap(find.text('Kirim Pembayaran'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      dataSource.submittedInvoiceId,
      '31111111-1111-4111-8111-111111111103',
    );
    expect(find.textContaining('berhasil diajukan'), findsWidgets);
  });

  testWidgets('detail tagihan warga menampilkan QRIS simulasi tanpa transaksi',
      (
    tester,
  ) async {
    final dataSource = _FakeFinanceDataSource()
      ..invoice = const InvoiceSummary(
        id: '31111111-1111-4111-8111-111111111103',
        bulan: 12,
        tahun: 2026,
        periode: 'Desember 2026',
        totalTagihan: 275000,
        status: 'BELUM_BAYAR',
        statusLabel: 'Belum dibayar',
      );

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'user-1', 'role': 'WARGA', 'nama': 'Budi'},
    );

    await tester.ensureVisible(find.text('Desember 2026').last);
    await tester.tap(find.text('Desember 2026').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final qrisSection = find.byKey(const Key('demo-qris-section'));

    expect(find.text('Detail Tagihan'), findsOneWidget);
    expect(qrisSection, findsOneWidget);
    expect(
      find.descendant(
        of: qrisSection,
        matching: find.text('Pembayaran melalui QRIS'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: qrisSection,
        matching: find.text('RT 04 / RW 07 Sukamaju (Demo)'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: qrisSection,
        matching: find.text('Metode pembayaran: QRIS (Simulasi)'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: qrisSection,
        matching: find.text(
          'QRIS DEMO — TIDAK DAPAT DIGUNAKAN UNTUK TRANSAKSI NYATA',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: qrisSection,
        matching: find.text('Nominal tagihan'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: qrisSection,
        matching: find.text('Rp 275.000'),
      ),
      findsOneWidget,
    );

    final qrisImage = find.descendant(
      of: qrisSection,
      matching: find.byType(Image),
    );
    expect(qrisImage, findsOneWidget);

    final image = tester.widget<Image>(qrisImage);
    expect(image.image, isA<AssetImage>());
    expect(
      (image.image as AssetImage).keyName,
      'assets/images/qris_simulasi_demo.png',
    );

    expect(
      find.descendant(of: qrisSection, matching: find.byType(FilledButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: qrisSection, matching: find.byType(ElevatedButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: qrisSection, matching: find.byType(OutlinedButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: qrisSection, matching: find.byType(TextButton)),
      findsNothing,
    );
    expect(find.text('Bayar Sekarang'), findsNothing);

    // QRIS hanya ilustrasi: tidak ada submit/verifikasi yang terpanggil dan
    // ringkasan yang ditampilkan tetap pada saldo/status semula.
    expect(dataSource.submittedInvoiceId, isNull);
    expect(dataSource.verifyCalls, isEmpty);
    expect(find.text('Rp 6.905.000'), findsWidgets);
    expect(find.text('Belum dibayar'), findsWidgets);

    // Alur bukti transfer yang sudah ada tetap dapat dibuka dari detail.
    await tester.ensureVisible(find.text('Bayar Tagihan Ini'));
    await tester.tap(find.text('Bayar Tagihan Ini'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Upload Bukti Transfer'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(dataSource.submittedInvoiceId, isNull);
  });

  testWidgets('pengurus melihat antrean dan dapat menerima pembayaran', (
    tester,
  ) async {
    final dataSource = _FakeFinanceDataSource()
      ..pending = const [
        PendingPayment(
          id: 'payment-1',
          invoiceId: 'invoice-1',
          periode: 'November 2026',
          jumlah: 150000,
          status: 'PENDING',
          statusLabel: 'Menunggu verifikasi',
          namaPembayar: 'Budi Santoso (Demo)',
        ),
      ];

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'ketua-1', 'role': 'KETUA_RT', 'nama': 'Ketua'},
    );

    expect(find.text('Verifikasi Pembayaran'), findsWidgets);
    expect(find.text('Budi Santoso (Demo)'), findsOneWidget);

    await tester.tap(find.text('Budi Santoso (Demo)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Terima'), findsOneWidget);
    expect(find.text('Tolak'), findsOneWidget);

    await tester.ensureVisible(find.text('Terima'));
    await tester.tap(find.text('Terima'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(dataSource.verifyCalls, ['payment-1:DITERIMA']);
  });

  testWidgets('pengurus tidak melihat tombol unggah bukti transfer', (
    tester,
  ) async {
    final dataSource = _FakeFinanceDataSource();

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'ketua-1', 'role': 'KETUA_RT', 'nama': 'Ketua'},
    );

    expect(find.text('Upload Bukti Transfer Manual'), findsNothing);

    await tester.ensureVisible(find.text('Desember 2026').last);
    await tester.tap(find.text('Desember 2026').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byKey(const Key('demo-qris-section')), findsNothing);
    expect(find.text('Pembayaran melalui QRIS'), findsNothing);
    expect(find.text('Bayar Tagihan Ini'), findsNothing);
    expect(dataSource.submittedInvoiceId, isNull);
  });

  test('CashAccountInfo hanya tersedia bila bank, nomor, dan nama lengkap', () {
    final complete = CashAccountInfo.fromJson(const {
      'bankName': 'Bank Demo Nusantara',
      'accountNumber': '8000-0001',
      'accountName': 'Kas RT 05 / RW 08 (Demo)',
      'isDemo': true,
    });
    final incomplete = CashAccountInfo.fromJson(const {
      'bankName': 'Bank Demo Nusantara',
      'accountNumber': '',
      'accountName': 'Kas RT 05 / RW 08 (Demo)',
      'isDemo': true,
    });

    expect(complete.available, isTrue);
    expect(complete.isDemo, isTrue);
    expect(incomplete.available, isFalse);
  });

  testWidgets('Ketua RT melihat informasi rekening kas demo', (tester) async {
    final dataSource = _FakeFinanceDataSource();

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'ketua-1', 'role': 'KETUA_RT', 'nama': 'Ketua'},
    );

    expect(find.text('Rekening Resmi Kas RT'), findsOneWidget);
    expect(find.text('Demo'), findsOneWidget);

    await tester.ensureVisible(find.text('Bank Demo Nusantara • 8000-0001'));

    expect(find.text('Bank Demo Nusantara • 8000-0001'), findsOneWidget);
    expect(find.text('Kas RT 05 / RW 08 (Demo)'), findsOneWidget);
    expect(
      find.text('Akun simulasi demo — jangan transfer nyata.'),
      findsOneWidget,
    );
    expect(find.text('Belum tersedia'), findsNothing);
  });

  testWidgets('rekening menampilkan fallback bila konfigurasi kosong', (
    tester,
  ) async {
    final dataSource = _FakeFinanceDataSource()
      ..cashAccount = const CashAccountInfo.unavailable();

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'user-1', 'role': 'WARGA', 'nama': 'Budi'},
    );

    await tester.ensureVisible(find.text('Informasi rekening'));

    expect(find.text('Belum tersedia'), findsWidgets);
    expect(find.textContaining('Bank Demo'), findsNothing);
  });

  testWidgets('tombol kontak menampilkan pengurus dari server', (tester) async {
    final dataSource = _FakeFinanceDataSource();

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'user-1', 'role': 'WARGA', 'nama': 'Budi'},
    );

    await tester.ensureVisible(find.text('Chat Pengurus Keuangan'));
    await tester.tap(find.text('Chat Pengurus Keuangan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Kontak Pengurus Keuangan'), findsOneWidget);
    expect(find.text('Ketua RT (Demo)'), findsOneWidget);
    expect(find.textContaining('081200000010'), findsWidgets);
  });
}
