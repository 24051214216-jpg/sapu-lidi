import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/agenda.dart';
import '../models/agenda_model.dart';

class AgendaRemoteDataSource {
  AgendaRemoteDataSource(this._dio);

  final Dio _dio;

  /// Daftar kegiatan dengan filter status turunan opsional.
  Future<List<AgendaEvent>> getEvents({
    String? status,
    bool? attendanceOpen,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.events,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (attendanceOpen == true) 'attendanceOpen': 'true',
      },
    );

    final data = _readData(response.data);
    final events = data['events'];

    if (events is! List) {
      throw const FormatException('Daftar kegiatan tidak ditemukan.');
    }

    return events
        .whereType<Map>()
        .map(
          (item) => AgendaModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  /// Detail satu kegiatan berdasarkan id.
  Future<AgendaEvent> getEvent(String id) async {
    final response = await _dio.get('${ApiEndpoints.events}/$id');

    final data = _readData(response.data);
    final event = data['event'];

    if (event is! Map) {
      throw const FormatException('Data kegiatan tidak ditemukan.');
    }

    return AgendaModel.fromJson(Map<String, dynamic>.from(event));
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons agenda tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data agenda.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data agenda tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
