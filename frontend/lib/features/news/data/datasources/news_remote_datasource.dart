import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/news_article.dart';
import '../models/news_article_model.dart';

class NewsRemoteDataSource {
  NewsRemoteDataSource(this._dio);

  final Dio _dio;

  /// Daftar berita dengan filter kategori/cakupan/pencarian/status.
  Future<List<NewsArticle>> getNews({
    String? kategori,
    String? cakupan,
    String? q,
    String? status,
    int? limit,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.news,
      queryParameters: {
        if (kategori != null && kategori.isNotEmpty) 'kategori': kategori,
        if (cakupan != null && cakupan.isNotEmpty) 'cakupan': cakupan,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (status != null && status.isNotEmpty) 'status': status,
        if (limit != null) 'limit': limit,
      },
    );

    final data = _readData(response.data);
    final news = data['news'];

    if (news is! List) {
      throw const FormatException('Daftar berita tidak ditemukan.');
    }

    return news
        .whereType<Map>()
        .map(
          (item) => NewsArticleModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  Future<NewsArticle> getNewsById(String id) async {
    final response = await _dio.get('${ApiEndpoints.news}/$id');

    final data = _readData(response.data);
    final news = data['news'];

    if (news is! Map) {
      throw const FormatException('Data berita tidak ditemukan.');
    }

    return NewsArticleModel.fromJson(Map<String, dynamic>.from(news));
  }

  Future<NewsArticle> createNews({
    required String judul,
    required String konten,
    required String kategori,
    String? gambarUrl,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.news,
      data: {
        'judul': judul,
        'konten': konten,
        'kategori': kategori,
        if (gambarUrl != null && gambarUrl.isNotEmpty) 'gambarUrl': gambarUrl,
      },
    );

    final data = _readData(response.data);
    final news = data['news'];

    if (news is! Map) {
      throw const FormatException('Data berita yang disimpan tidak ditemukan.');
    }

    return NewsArticleModel.fromJson(Map<String, dynamic>.from(news));
  }

  Future<NewsArticle> updateNews(
    String id, {
    String? judul,
    String? konten,
    String? kategori,
    String? gambarUrl,
  }) async {
    final response = await _dio.put(
      '${ApiEndpoints.news}/$id',
      data: {
        if (judul != null) 'judul': judul,
        if (konten != null) 'konten': konten,
        if (kategori != null) 'kategori': kategori,
        if (gambarUrl != null) 'gambarUrl': gambarUrl,
      },
    );

    final data = _readData(response.data);
    final news = data['news'];

    if (news is! Map) {
      throw const FormatException(
          'Data berita yang diperbarui tidak ditemukan.');
    }

    return NewsArticleModel.fromJson(Map<String, dynamic>.from(news));
  }

  Future<NewsArticle> updateNewsStatus(String id, String status) async {
    final response = await _dio.patch(
      '${ApiEndpoints.news}/$id/status',
      data: {'status': status},
    );

    final data = _readData(response.data);
    final news = data['news'];

    if (news is! Map) {
      throw const FormatException(
          'Data berita yang diperbarui tidak ditemukan.');
    }

    return NewsArticleModel.fromJson(Map<String, dynamic>.from(news));
  }

  Future<NewsArticle> deleteNews(String id) async {
    final response = await _dio.delete('${ApiEndpoints.news}/$id');

    final data = _readData(response.data);
    final news = data['news'];

    if (news is! Map) {
      throw const FormatException('Data berita yang dihapus tidak ditemukan.');
    }

    return NewsArticleModel.fromJson(Map<String, dynamic>.from(news));
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons berita tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data berita.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data berita tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
