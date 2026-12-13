import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/finance/data/datasources/finance_remote_datasource.dart';

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late FinanceRemoteDataSource dataSource;

  setUp(() {
    adapter = _FakeHttpClientAdapter();

    dio = Dio(
      BaseOptions(
        baseUrl: 'https://sapulidi.test/api/v1',
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.httpClientAdapter = adapter;
    dataSource = FinanceRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('meminta ringkasan keuangan ke endpoint finance/summary', () async {
    adapter.enqueue({
      'success': true,
      'message': 'Ringkasan keuangan berhasil diambil.',
      'data': {
        'kas': {
          'saldo': 6905000,
          'totalMasuk': 8250000,
          'totalKeluar': 1345000,
        },
        'tagihanAktif': {
          'id': 'invoice-2',
          'bulan': 12,
          'tahun': 2026,
          'periode': 'Desember 2026',
          'totalTagihan': '150000.00',
          'status': 'BELUM_BAYAR',
          'statusLabel': 'Belum dibayar',
        },
        'tagihan': [
          {
            'id': 'invoice-2',
            'bulan': 12,
            'tahun': 2026,
            'periode': 'Desember 2026',
            'totalTagihan': '150000.00',
            'status': 'BELUM_BAYAR',
            'statusLabel': 'Belum dibayar',
          },
        ],
        'pembayaran': [
          {
            'id': 'payment-1',
            'invoiceId': 'invoice-1',
            'periode': 'November 2026',
            'jumlah': '150000.00',
            'status': 'DITERIMA',
            'statusLabel': 'Diterima',
            'createdAt': '2026-11-01T00:00:00.000Z',
          },
        ],
      },
    });

    final summary = await dataSource.getSummary();

    expect(adapter.requests.single.path, '/finance/summary');
    expect(summary.kas.saldo, 6905000);
    expect(summary.kas.totalMasuk, 8250000);
    expect(summary.kas.totalKeluar, 1345000);
    expect(summary.tagihanAktif?.periode, 'Desember 2026');
    expect(summary.tagihanAktif?.isLunas, isFalse);
    expect(summary.tagihan.single.totalTagihan, 150000);
    expect(summary.pembayaran.single.statusLabel, 'Diterima');
    expect(summary.pembayaran.single.createdAt, isNotNull);
  });

  test('menerima ringkasan tanpa tagihan aktif', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'kas': {'saldo': 0, 'totalMasuk': 0, 'totalKeluar': 0},
        'tagihanAktif': null,
        'tagihan': <dynamic>[],
        'pembayaran': <dynamic>[],
      },
    });

    final summary = await dataSource.getSummary();

    expect(summary.tagihanAktif, isNull);
    expect(summary.tagihan, isEmpty);
    expect(summary.pembayaran, isEmpty);
  });

  test('mengajukan pembayaran sebagai multipart dengan bukti', () async {
    adapter.enqueue({
      'success': true,
      'message':
          'Pembayaran berhasil diajukan dan menunggu verifikasi pengurus.',
      'data': {
        'payment': {
          'id': 'payment-2',
          'invoiceId': 'invoice-2',
          'periode': 'Desember 2026',
          'jumlah': 150000,
          'status': 'PENDING',
          'statusLabel': 'Menunggu verifikasi',
          'createdAt': '2026-12-12T00:00:00.000Z',
        },
      },
    });

    final payment = await dataSource.submitPayment(
      invoiceId: 'invoice-2',
      jumlah: 150000,
      buktiBytes: Uint8List.fromList([0xff, 0xd8, 0xff]),
      buktiFilename: 'bukti.jpg',
    );

    final request = adapter.requests.single;
    expect(request.path, '/finance/payments');
    expect(request.method, 'POST');

    final formData = request.data;
    expect(formData, isA<FormData>());
    final data = formData as FormData;
    final fields = {for (final field in data.fields) field.key: field.value};
    expect(fields['invoiceId'], 'invoice-2');
    expect(fields['jumlah'], '150000');
    expect(data.files.single.value.filename, 'bukti.jpg');

    expect(payment.status, 'PENDING');
  });

  test('mengambil antrean verifikasi pengurus', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'payments': [
          {
            'id': 'payment-1',
            'invoiceId': 'invoice-1',
            'periode': 'November 2026',
            'jumlah': 150000,
            'status': 'PENDING',
            'statusLabel': 'Menunggu verifikasi',
            'namaPembayar': 'Budi Santoso (Demo)',
            'blokRumah': 'A',
            'noRumah': '1',
          },
        ],
        'total': 1,
      },
    });

    final pending = await dataSource.getPendingPayments();

    expect(adapter.requests.single.path, '/finance/payments/pending');
    expect(pending.single.namaPembayar, 'Budi Santoso (Demo)');
  });

  test('verifikasi pembayaran mengirim PATCH dengan keputusan', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'payment': {
          'id': 'payment-1',
          'invoiceId': 'invoice-1',
          'periode': 'November 2026',
          'jumlah': 150000,
          'status': 'DITERIMA',
          'statusLabel': 'Diterima',
        },
      },
    });

    final payment = await dataSource.verifyPayment('payment-1', 'DITERIMA');

    final request = adapter.requests.single;
    expect(request.path, '/finance/payments/payment-1/verify');
    expect(request.method, 'PATCH');
    expect(request.data, {'status': 'DITERIMA'});
    expect(payment.status, 'DITERIMA');
  });

  test('mengambil kontak pengurus dari server', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'contacts': [
          {
            'id': 'ketua-1',
            'nama': 'Ketua RT (Demo)',
            'noHp': '081200000010',
            'role': 'KETUA_RT',
            'roleLabel': 'Ketua RT',
          },
        ],
      },
    });

    final contacts = await dataSource.getContacts();

    expect(adapter.requests.single.path, '/finance/contacts');
    expect(contacts.single.nama, 'Ketua RT (Demo)');
    expect(contacts.single.noHp, '081200000010');
  });

  test('menampilkan pesan server jika permintaan ditolak', () async {
    adapter.enqueue({
      'success': false,
      'message': 'Sesi kamu sudah berakhir.',
    });

    expect(
      () => dataSource.getSummary(),
      throwsA(
        predicate<Exception>(
          (error) => error.toString().contains('Sesi kamu sudah berakhir.'),
        ),
      ),
    );
  });

  test('menolak respons dengan format tidak valid', () async {
    adapter.enqueue('bukan json object');

    expect(
      () => dataSource.getSummary(),
      throwsA(isA<FormatException>()),
    );
  });

  test('menolak respons tanpa data kas', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'tagihanAktif': null,
        'tagihan': <dynamic>[],
        'pembayaran': <dynamic>[],
      },
    });

    expect(
      () => dataSource.getSummary(),
      throwsA(isA<FormatException>()),
    );
  });
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final List<dynamic> _responses = [];

  void enqueue(dynamic response) {
    _responses.add(response);
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    if (_responses.isEmpty) {
      throw StateError('Tidak ada response tiruan yang disiapkan.');
    }

    return ResponseBody.fromString(
      jsonEncode(_responses.removeAt(0)),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
