import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/letter_request.dart';
import '../../domain/entities/letter_type.dart';
import '../models/letter_request_model.dart';
import '../models/letter_type_model.dart';

class LetterRemoteDataSource {
  LetterRemoteDataSource(this._dio);

  final Dio _dio;

  /// Katalog kategori surat untuk form pengajuan.
  Future<List<LetterType>> getLetterTypes() async {
    final response = await _dio.get('${ApiEndpoints.letters}/types');
    final data = _readData(response.data);
    final types = data['types'];

    if (types is! List) {
      throw const FormatException('Daftar jenis surat tidak ditemukan.');
    }

    return types
        .whereType<Map>()
        .map(
          (item) => LetterTypeModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  /// Riwayat pengajuan milik warga, atau seluruh pengajuan untuk pengurus.
  Future<List<LetterRequest>> getLetters({String? status}) async {
    final response = await _dio.get(
      ApiEndpoints.letters,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    final data = _readData(response.data);
    final letters = data['letters'];

    if (letters is! List) {
      throw const FormatException('Daftar pengajuan surat tidak ditemukan.');
    }

    return letters
        .whereType<Map>()
        .map(
          (item) => LetterRequestModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Future<LetterRequest> getLetterDetail(String letterId) async {
    final response = await _dio.get('${ApiEndpoints.letters}/$letterId');
    final data = _readData(response.data);
    final letter = data['letter'];

    if (letter is! Map) {
      throw const FormatException('Detail pengajuan surat tidak ditemukan.');
    }

    return LetterRequestModel.fromJson(Map<String, dynamic>.from(letter));
  }

  Future<LetterRequest> createLetter({
    required String jenisSurat,
    required String keperluan,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.letters,
      data: {
        'jenisSurat': jenisSurat,
        'keperluan': keperluan,
      },
    );

    final data = _readData(response.data);
    final letter = data['letter'];

    if (letter is! Map) {
      throw const FormatException(
          'Data pengajuan yang disimpan tidak ditemukan.');
    }

    return LetterRequestModel.fromJson(Map<String, dynamic>.from(letter));
  }

  Future<LetterRequest> updateLetterStatus(
    String letterId,
    String status,
  ) async {
    final response = await _dio.patch(
      '${ApiEndpoints.letters}/$letterId/status',
      data: {'status': status},
    );

    final data = _readData(response.data);
    final letter = data['letter'];

    if (letter is! Map) {
      throw const FormatException(
        'Data pengajuan yang diperbarui tidak ditemukan.',
      );
    }

    return LetterRequestModel.fromJson(Map<String, dynamic>.from(letter));
  }

  /// PDF surat resmi (hanya setelah disetujui Ketua RT).
  Future<Uint8List> downloadOfficialPdf(String letterId) {
    return _downloadBytes('${ApiEndpoints.letters}/$letterId/pdf');
  }

  /// PDF bukti pengajuan untuk status apa pun.
  Future<Uint8List> downloadReceiptPdf(String letterId) {
    return _downloadBytes('${ApiEndpoints.letters}/$letterId/receipt.pdf');
  }

  Future<Uint8List> _downloadBytes(String path) async {
    final response = await _dio.get(
      path,
      options: Options(responseType: ResponseType.bytes),
    );

    final data = response.data;

    if (data is List<int>) {
      return Uint8List.fromList(data);
    }

    throw const FormatException('Berkas PDF surat tidak valid.');
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons e-surat tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data e-surat.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data e-surat tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
