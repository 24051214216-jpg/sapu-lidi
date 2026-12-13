import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';

class AuthProfileRemoteDataSource {
  AuthProfileRemoteDataSource(this._dio);

  final Dio _dio;

  /// Mengambil profil pengguna yang sedang login.
  /// Access token ditambahkan otomatis oleh DioClient.
  Future<Map<String, dynamic>> getCurrentUser() async {
    final response = await _dio.get(ApiEndpoints.currentUser);

    final body = response.data;

    if (body is! Map) {
      throw Exception('Format respons profil tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal mengambil profil pengguna.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw Exception('Data profil pengguna tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }

  /// Mengubah nama tampilan pengguna yang sedang login.
  Future<Map<String, dynamic>> updateName(String nama) async {
    final response = await _dio.patch(
      ApiEndpoints.currentUser,
      data: {'nama': nama},
    );

    final body = response.data;

    if (body is! Map) {
      throw Exception('Format respons profil tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memperbarui nama profil.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw Exception('Data profil pengguna tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
