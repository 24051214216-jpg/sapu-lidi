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

  @override
  Future<FinanceSummary> getSummary() async {
    return const FinanceSummary(
      kas: CashSummary(
        saldo: 6905000,
        totalMasuk: 8250000,
        totalKeluar: 1345000,
      ),
      tagihanAktif: _invoice,
      tagihan: [_invoice],
      pembayaran: [],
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
