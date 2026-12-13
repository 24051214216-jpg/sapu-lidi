import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/aspiration.dart';
import '../models/aspiration_model.dart';

class AspirationRemoteDataSource {
  AspirationRemoteDataSource(this._dio);

  final Dio _dio;

  Future<AspirationListResult> getAspirations({
    String? kategori,
    String? status,
    String? q,
    bool? mineOnly,
    int? limit,
    int? offset,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.aspirations,
      queryParameters: {
        if (kategori != null && kategori.isNotEmpty) 'kategori': kategori,
        if (status != null && status.isNotEmpty) 'status': status,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (mineOnly == true) 'mineOnly': 'true',
        if (limit != null) 'limit': limit,
        if (offset != null) 'offset': offset,
      },
    );

    final data = _readData(response.data);
    final aspirations = data['aspirations'];

    if (aspirations is! List) {
      throw const FormatException('Daftar aspirasi tidak ditemukan.');
    }

    final counts = data['counts'];

    return AspirationListResult(
      items: aspirations
          .whereType<Map>()
          .map(
            (item) => AspirationModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(growable: false),
      total: _toInt(data['total']),
      diusulkan: counts is Map ? _toInt(counts['diusulkan']) : 0,
      diproses: counts is Map ? _toInt(counts['diproses']) : 0,
      selesai: counts is Map ? _toInt(counts['selesai']) : 0,
    );
  }

  Future<({Aspiration aspiration, List<AspirationComment> comments})>
      getAspirationDetail(String id) async {
    final response = await _dio.get('${ApiEndpoints.aspirations}/$id');

    final data = _readData(response.data);
    final aspiration = data['aspiration'];
    final comments = data['comments'];

    if (aspiration is! Map) {
      throw const FormatException('Data aspirasi tidak ditemukan.');
    }

    return (
      aspiration: AspirationModel.fromJson(
        Map<String, dynamic>.from(aspiration),
      ),
      comments: comments is List
          ? comments
              .whereType<Map>()
              .map(
                (item) => AspirationModel.commentFromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false)
          : const <AspirationComment>[],
    );
  }

  Future<Aspiration> createAspiration({
    required String judul,
    required String isi,
    required String kategori,
    String? gambarUrl,
    String? gambarCaption,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.aspirations,
      data: {
        'judul': judul,
        'isi': isi,
        'kategori': kategori,
        if (gambarUrl != null && gambarUrl.isNotEmpty) 'gambarUrl': gambarUrl,
        if (gambarCaption != null && gambarCaption.isNotEmpty)
          'gambarCaption': gambarCaption,
      },
    );

    return _readAspiration(response.data);
  }

  Future<Aspiration> updateAspiration(
    String id, {
    String? judul,
    String? isi,
    String? kategori,
    String? gambarUrl,
    String? gambarCaption,
  }) async {
    final response = await _dio.put(
      '${ApiEndpoints.aspirations}/$id',
      data: {
        if (judul != null) 'judul': judul,
        if (isi != null) 'isi': isi,
        if (kategori != null) 'kategori': kategori,
        if (gambarUrl != null) 'gambarUrl': gambarUrl,
        if (gambarCaption != null) 'gambarCaption': gambarCaption,
      },
    );

    return _readAspiration(response.data);
  }

  Future<Aspiration> deleteAspiration(String id) async {
    final response = await _dio.delete('${ApiEndpoints.aspirations}/$id');

    return _readAspiration(response.data);
  }

  Future<Aspiration> supportAspiration(String id) async {
    final response = await _dio.post(
      '${ApiEndpoints.aspirations}/$id/support',
    );

    return _readAspiration(response.data);
  }

  Future<Aspiration> unsupportAspiration(String id) async {
    final response = await _dio.delete(
      '${ApiEndpoints.aspirations}/$id/support',
    );

    return _readAspiration(response.data);
  }

  Future<AspirationComment> addComment(String id, String isi) async {
    final response = await _dio.post(
      '${ApiEndpoints.aspirations}/$id/comments',
      data: {'isi': isi},
    );

    final data = _readData(response.data);
    final comment = data['comment'];

    if (comment is! Map) {
      throw const FormatException(
          'Data komentar yang disimpan tidak ditemukan.');
    }

    return AspirationModel.commentFromJson(
      Map<String, dynamic>.from(comment),
    );
  }

  Future<Aspiration> updateAspirationStatus(
    String id,
    String status, {
    String? alasan,
    String? tanggapan,
  }) async {
    final response = await _dio.patch(
      '${ApiEndpoints.aspirations}/$id/status',
      data: {
        'status': status,
        if (alasan != null && alasan.isNotEmpty) 'alasan': alasan,
        if (tanggapan != null && tanggapan.isNotEmpty) 'tanggapan': tanggapan,
      },
    );

    return _readAspiration(response.data);
  }

  Aspiration _readAspiration(Object? body) {
    final data = _readData(body);
    final aspiration = data['aspiration'];

    if (aspiration is! Map) {
      throw const FormatException(
        'Data aspirasi yang disimpan tidak ditemukan.',
      );
    }

    return AspirationModel.fromJson(Map<String, dynamic>.from(aspiration));
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons aspirasi tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data aspirasi.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data aspirasi tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }

  static int _toInt(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
