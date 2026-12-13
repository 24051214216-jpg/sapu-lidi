import 'package:sapu_lidi/features/agenda/domain/entities/agenda.dart';

/// Model JSON kegiatan agenda dari API.
class AgendaModel {
  static AgendaEvent fromJson(Map<String, dynamic> json) {
    return AgendaEvent(
      id: json['id']?.toString() ?? '',
      judul: json['judul']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString() ?? '',
      lokasi: json['lokasi']?.toString() ?? '',
      mulaiAt: _toDateTime(json['mulaiAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      selesaiAt: _toDateTime(json['selesaiAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      latitude: _toDoubleOrNull(json['latitude']),
      longitude: _toDoubleOrNull(json['longitude']),
      status: json['status']?.toString() ?? 'AKAN_DATANG',
      statusLabel: json['statusLabel']?.toString() ?? '',
      isAttendanceOpen: json['isAttendanceOpen'] == true,
      rewardsEligible: json['rewardsEligible'] == true,
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
    );
  }

  static double? _toDoubleOrNull(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static DateTime? _toDateTime(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
