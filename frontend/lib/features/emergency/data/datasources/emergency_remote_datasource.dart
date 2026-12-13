import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/emergency_contact.dart';
import '../../domain/entities/emergency_report.dart';
import '../models/emergency_contact_model.dart';
import '../models/emergency_report_model.dart';

class EmergencyRemoteDataSource {
  EmergencyRemoteDataSource(this._dio);

  final Dio _dio;

  /// Daftar laporan SOS milik warga atau seluruh laporan untuk petugas.
  Future<List<EmergencyReport>> getEmergencies({String? status}) async {
    final response = await _dio.get(
      ApiEndpoints.emergencies,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    final data = _readData(response.data);
    final sosRequests = data['sosRequests'];

    if (sosRequests is! List) {
      throw const FormatException('Daftar laporan SOS tidak ditemukan.');
    }

    return sosRequests
        .whereType<Map>()
        .map(
          (item) => EmergencyReportModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Future<EmergencyReport> createEmergency({
    required String kategori,
    required double latitude,
    required double longitude,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.emergencies,
      data: {
        'kategori': kategori,
        'latitude': latitude,
        'longitude': longitude,
      },
    );

    final data = _readData(response.data);
    final sosRequest = data['sosRequest'];

    if (sosRequest is! Map) {
      throw const FormatException(
        'Data laporan SOS yang disimpan tidak ditemukan.',
      );
    }

    return EmergencyReportModel.fromJson(
      Map<String, dynamic>.from(sosRequest),
    );
  }

  Future<EmergencyReport> updateEmergencyStatus(
    String sosId,
    String status,
  ) async {
    final response = await _dio.patch(
      '${ApiEndpoints.emergencies}/$sosId/status',
      data: {'status': status},
    );

    final data = _readData(response.data);
    final sosRequest = data['sosRequest'];

    if (sosRequest is! Map) {
      throw const FormatException(
        'Data laporan SOS yang diperbarui tidak ditemukan.',
      );
    }

    return EmergencyReportModel.fromJson(
      Map<String, dynamic>.from(sosRequest),
    );
  }

  /// Kontak darurat lingkungan dari data pengguna server.
  Future<List<EmergencyContact>> getContacts() async {
    final response = await _dio.get('${ApiEndpoints.emergencies}/contacts');

    final data = _readData(response.data);
    final contacts = data['contacts'];

    if (contacts is! List) {
      throw const FormatException('Daftar kontak darurat tidak ditemukan.');
    }

    return contacts
        .whereType<Map>()
        .map(
          (item) => EmergencyContactModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons SOS tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses laporan SOS.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data SOS tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
