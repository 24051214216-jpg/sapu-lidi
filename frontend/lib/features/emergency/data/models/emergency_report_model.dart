import 'package:sapu_lidi/features/emergency/domain/entities/emergency_report.dart';

/// Model JSON laporan SOS dari API.
class EmergencyReportModel {
  static EmergencyReport fromJson(Map<String, dynamic> json) {
    return EmergencyReport(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      kategori: json['kategori']?.toString() ?? '',
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      status: json['status']?.toString() ?? 'MENUNGGU',
      statusLabel: json['statusLabel']?.toString() ?? '',
      isFinal: json['isFinal'] == true,
      namaPelapor: json['namaPelapor']?.toString(),
      noHpPemohon: json['noHpPemohon']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
    );
  }

  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _toDateTime(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
