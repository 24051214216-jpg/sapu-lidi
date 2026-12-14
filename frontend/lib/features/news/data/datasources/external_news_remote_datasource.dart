import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/external_news_article.dart';
import '../models/external_news_model.dart';

class ExternalNewsRemoteDataSource {
  ExternalNewsRemoteDataSource(this._dio);

  final Dio _dio;

  /// Mengambil warta terkini dari cache backend; server menyegarkan cache
  /// dari kanal RSS media bila sudah kedaluwarsa.
  Future<ExternalNewsFeed> getExternalNews({
    String? sumber,
    String? q,
    int? limit,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.externalNews,
      queryParameters: {
        if (sumber != null && sumber.isNotEmpty) 'sumber': sumber,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (limit != null) 'limit': limit,
      },
    );

    final data = _readData(response.data);
    return ExternalNewsModel.feedFromJson(data);
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons warta terkini tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal mengambil warta terkini.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data warta terkini tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
