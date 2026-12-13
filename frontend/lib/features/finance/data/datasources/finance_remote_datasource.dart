import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../models/finance_summary_model.dart';

class FinanceRemoteDataSource {
  FinanceRemoteDataSource(this._dio);

  final Dio _dio;

  /// Mengambil ringkasan keuangan warga yang sedang login.
  /// Access token ditambahkan otomatis oleh DioClient.
  Future<FinanceSummary> getSummary() async {
    final response = await _dio.get(ApiEndpoints.financeSummary);

    final body = response.data;

    if (body is! Map) {
      throw const FormatException('Format respons keuangan tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal mengambil data keuangan.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data keuangan tidak ditemukan.');
    }

    return FinanceSummary.fromJson(Map<String, dynamic>.from(data));
  }

  /// Mengajukan pembayaran iuran dengan berkas bukti transfer.
  Future<PaymentSummary> submitPayment({
    required String invoiceId,
    required double jumlah,
    required Uint8List buktiBytes,
    required String buktiFilename,
  }) async {
    final formData = FormData.fromMap({
      'invoiceId': invoiceId,
      'jumlah': jumlah.toStringAsFixed(0),
      'bukti': MultipartFile.fromBytes(
        buktiBytes,
        filename: buktiFilename,
      ),
    });

    final response = await _dio.post(
      ApiEndpoints.financePayments,
      data: formData,
    );

    final data = _readData(response.data);
    final payment = data['payment'];

    if (payment is! Map) {
      throw const FormatException(
          'Data pembayaran yang disimpan tidak ditemukan.');
    }

    return PaymentSummary.fromJson(Map<String, dynamic>.from(payment));
  }

  /// Antrean pembayaran menunggu verifikasi (khusus pengurus).
  Future<List<PendingPayment>> getPendingPayments() async {
    final response = await _dio.get('${ApiEndpoints.financePayments}/pending');

    final data = _readData(response.data);
    final payments = data['payments'];

    if (payments is! List) {
      throw const FormatException('Daftar pembayaran tidak ditemukan.');
    }

    return payments
        .whereType<Map>()
        .map(
          (item) => PendingPayment.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  /// Keputusan pengurus atas satu pembayaran (DITERIMA/DITOLAK).
  Future<PaymentSummary> verifyPayment(String paymentId, String status) async {
    final response = await _dio.patch(
      '${ApiEndpoints.financePayments}/$paymentId/verify',
      data: {'status': status},
    );

    final data = _readData(response.data);
    final payment = data['payment'];

    if (payment is! Map) {
      throw const FormatException(
          'Data pembayaran yang disimpan tidak ditemukan.');
    }

    return PaymentSummary.fromJson(Map<String, dynamic>.from(payment));
  }

  /// Berkas bukti transfer suatu pembayaran (pemilik/pengurus).
  Future<Uint8List> getProofBytes(String paymentId) async {
    final response = await _dio.get(
      '${ApiEndpoints.financePayments}/$paymentId/proof',
      options: Options(responseType: ResponseType.bytes),
    );

    final data = response.data;

    if (data is List<int>) {
      return Uint8List.fromList(data);
    }

    throw const FormatException('Bukti transfer tidak valid.');
  }

  /// PDF laporan kas dari server.
  Future<Uint8List> downloadCashReportPdf() async {
    final response = await _dio.get(
      ApiEndpoints.financeCashReport,
      options: Options(responseType: ResponseType.bytes),
    );

    final data = response.data;

    if (data is List<int>) {
      return Uint8List.fromList(data);
    }

    throw const FormatException('PDF laporan kas tidak valid.');
  }

  /// Kontak pengurus keuangan dari data pengguna server.
  Future<List<FinanceContact>> getContacts() async {
    final response = await _dio.get(ApiEndpoints.financeContacts);

    final data = _readData(response.data);
    final contacts = data['contacts'];

    if (contacts is! List) {
      throw const FormatException('Daftar kontak tidak ditemukan.');
    }

    return contacts
        .whereType<Map>()
        .map(
          (item) => FinanceContact.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons keuangan tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data keuangan.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data keuangan tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
