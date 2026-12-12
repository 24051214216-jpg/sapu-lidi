import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/attendance_record.dart';
import '../models/attendance_record_model.dart';

class AttendanceRemoteDataSource {
  AttendanceRemoteDataSource(this._dio);

  final Dio _dio;

  /// Daftar absensi milik warga atau seluruh absensi untuk petugas.
  Future<List<AttendanceRecord>> getAttendances({String? eventId}) async {
    final response = await _dio.get(
      ApiEndpoints.attendances,
      queryParameters: {
        if (eventId != null && eventId.isNotEmpty) 'eventId': eventId,
      },
    );

    final data = _readData(response.data);
    final attendances = data['attendances'];

    if (attendances is! List) {
      throw const FormatException('Daftar absensi tidak ditemukan.');
    }

    return attendances
        .whereType<Map>()
        .map(
          (item) => AttendanceRecordModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  /// Mengirim absensi sebagai multipart/form-data.
  ///
  /// Foto selalu dikirim sebagai berkas biner; database hanya
  /// menyimpan path berkas pada private storage di server.
  Future<AttendanceRecord> createAttendance({
    required String eventId,
    required double latitude,
    required double longitude,
    required bool isMocked,
    required Uint8List photoBytes,
    required String photoFilename,
  }) async {
    final formData = FormData.fromMap({
      'eventId': eventId,
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'isMocked': isMocked ? 'true' : 'false',
      'foto': MultipartFile.fromBytes(
        photoBytes,
        filename: photoFilename,
      ),
    });

    final response = await _dio.post(
      ApiEndpoints.attendances,
      data: formData,
    );

    final data = _readData(response.data);
    final attendance = data['attendance'];

    if (attendance is! Map) {
      throw const FormatException(
        'Data absensi yang disimpan tidak ditemukan.',
      );
    }

    return AttendanceRecordModel.fromJson(
      Map<String, dynamic>.from(attendance),
    );
  }

  /// Mengunduh foto selfie melalui endpoint terautentikasi.
  Future<Uint8List> getAttendancePhoto(String attendanceId) async {
    final response = await _dio.get<List<int>>(
      '${ApiEndpoints.attendances}/$attendanceId/photo',
      options: Options(responseType: ResponseType.bytes),
    );

    final bytes = response.data;

    if (bytes == null) {
      throw const FormatException('Foto absensi tidak ditemukan.');
    }

    return Uint8List.fromList(bytes);
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons absensi tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data absensi.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data absensi tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
