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
}
