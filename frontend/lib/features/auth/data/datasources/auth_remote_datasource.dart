import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../models/auth_session_model.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._dio);

  final Dio _dio;

  /// Registrasi membuat akun dan langsung meminta OTP verifikasi email.
  /// Session belum diterbitkan sampai OTP registrasi berhasil diverifikasi.
  Future<Map<String, dynamic>> register({
    required String nama,
    required String noHp,
    required String email,
    required String blokRumah,
    required String noRumah,
    required String password,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.register,
      data: {
        'nama': nama,
        'noHp': noHp,
        'email': email.trim().toLowerCase(),
        'blokRumah': blokRumah,
        'noRumah': noRumah,
        'password': password,
      },
    );

    final body = _readBody(response.data);
    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Pendaftaran warga gagal.',
      );
    }

    final data = _readData(body);
    final emailMasked = data['emailMasked']?.toString() ?? '';
    if (emailMasked.isEmpty) {
      throw Exception(
        'Server belum mengembalikan alamat email tujuan verifikasi.',
      );
    }

    return {
      'emailMasked': emailMasked,
      'expiresIn': _readExpiresIn(data['expiresIn']),
      'purpose': data['purpose']?.toString() ?? 'REGISTRATION',
    };
  }

  /// Mengirim ulang OTP verifikasi registrasi ketika pengguna meminta resend.
  Future<Map<String, dynamic>> requestRegistrationOtp({
    required String noHp,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.requestOtp,
      data: {
        'noHp': noHp,
        'purpose': 'REGISTRATION',
      },
    );

    final body = _readBody(response.data);
    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal mengirim ulang OTP registrasi.',
      );
    }

    return {
      'emailMasked': body['emailMasked']?.toString() ?? '',
      'expiresIn': _readExpiresIn(body['expiresIn']),
    };
  }

  /// Memverifikasi email pendaftaran dan menerima session setelah OTP valid.
  Future<AuthSessionModel> verifyRegistrationOtp({
    required String noHp,
    required String otp,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.verifyOtp,
      data: {
        'noHp': noHp,
        'purpose': 'REGISTRATION',
        'otp': otp,
      },
    );

    final body = _readBody(response.data);
    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Verifikasi email pendaftaran gagal.',
      );
    }

    final data = _readData(body);
    final session = AuthSessionModel.fromJson(data);
    if (session.accessToken.isEmpty) {
      throw Exception(
        'Server tidak mengembalikan access token setelah verifikasi email.',
      );
    }
    return session;
  }

  /// Login rutin: memvalidasi nomor HP dan password lalu menerima session.
  /// Tidak ada OTP saat login. OTP hanya untuk registrasi dan reset password.
  Future<AuthSessionModel> login({
    required String noHp,
    required String password,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.login,
      data: {
        'noHp': noHp,
        'password': password,
      },
    );

    final body = _readBody(response.data);
    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Login gagal. Periksa nomor HP dan password.',
      );
    }

    final data = _readData(body);
    final session = AuthSessionModel.fromJson(data);
    if (session.accessToken.isEmpty) {
      throw Exception('Server tidak mengembalikan access token setelah login.');
    }
    return session;
  }

  Future<Map<String, dynamic>> requestPasswordResetOtp({
    required String noHp,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.requestOtp,
      data: {
        'noHp': noHp,
        'purpose': 'RESET_PASSWORD',
      },
    );

    final body = _readBody(response.data);
    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ??
            'Gagal mengirim OTP untuk reset password.',
      );
    }

    return {
      'expiresIn': _readExpiresIn(body['expiresIn']),
      'emailMasked': body['emailMasked']?.toString() ?? '',
    };
  }

  Future<String> verifyPasswordResetOtp({
    required String noHp,
    required String otp,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.verifyOtp,
      data: {
        'noHp': noHp,
        'purpose': 'RESET_PASSWORD',
        'otp': otp,
      },
    );

    final body = _readBody(response.data);
    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Verifikasi OTP reset password gagal.',
      );
    }

    final data = _readData(body);
    final resetToken = data['resetToken']?.toString();
    if (resetToken == null || resetToken.isEmpty) {
      throw Exception('Server tidak mengembalikan token untuk reset password.');
    }
    return resetToken;
  }

  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.resetPassword,
      data: {
        'resetToken': resetToken,
        'newPassword': newPassword,
      },
    );

    final body = _readBody(response.data);
    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Password gagal diperbarui.',
      );
    }
  }

  int _readExpiresIn(dynamic value) {
    return int.tryParse(value?.toString() ?? '') ?? 300;
  }

  Map<String, dynamic> _readBody(dynamic responseData) {
    if (responseData is Map<String, dynamic>) return responseData;
    throw Exception('Format respons server tidak valid.');
  }

  Map<String, dynamic> _readData(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is Map<String, dynamic>) return data;
    throw Exception('Data respons server tidak ditemukan.');
  }
}
