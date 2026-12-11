import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/guest_report.dart';
import '../models/guest_report_model.dart';

class GuestRemoteDataSource {
  GuestRemoteDataSource(this._dio);

  final Dio _dio;

  /// Daftar tamu milik warga (atau seluruh tamu untuk petugas).
  Future<List<GuestReport>> getGuests({String? status}) async {
    final response = await _dio.get(
      ApiEndpoints.guests,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    final data = _readData(response.data);

    final guests = data['guests'];

    if (guests is! List) {
      throw const FormatException('Daftar tamu tidak ditemukan.');
    }

    return guests
        .whereType<Map>()
        .map(
          (item) => GuestReportModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Future<GuestReport> createGuest({
    required String namaTamu,
    required String nikTamu,
    required String hubungan,
    required DateTime tglMulai,
    required DateTime tglSelesai,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.guests,
      data: {
        'namaTamu': namaTamu,
        'nikTamu': nikTamu,
        'hubungan': hubungan,
        'tglMulai': _dateOnly(tglMulai),
        'tglSelesai': _dateOnly(tglSelesai),
      },
    );

    final data = _readData(response.data);
    final guest = data['guest'];

    if (guest is! Map) {
      throw const FormatException('Data tamu yang disimpan tidak ditemukan.');
    }

    return GuestReportModel.fromJson(Map<String, dynamic>.from(guest));
  }

  Future<GuestReport> checkoutGuest(String guestId) async {
    final response = await _dio.patch(
      '${ApiEndpoints.guests}/$guestId/checkout',
    );

    final data = _readData(response.data);
    final guest = data['guest'];

    if (guest is! Map) {
      throw const FormatException('Data tamu yang diperbarui tidak ditemukan.');
    }

    return GuestReportModel.fromJson(Map<String, dynamic>.from(guest));
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons buku tamu tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data buku tamu.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data buku tamu tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }

  String _dateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
