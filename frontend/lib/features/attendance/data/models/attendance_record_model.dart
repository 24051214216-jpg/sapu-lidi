import 'package:sapu_lidi/features/attendance/domain/entities/attendance_record.dart';

/// Model JSON absensi dari API.
class AttendanceRecordModel {
  static AttendanceRecord fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      fotoSelfie: json['fotoSelfie']?.toString() ?? '',
      isMocked: json['isMocked'] == true,
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      waktuAbsen: _toDateTime(json['waktuAbsen']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      namaPeserta: json['namaPeserta']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      eventJudul: json['eventJudul']?.toString(),
      eventLokasi: json['eventLokasi']?.toString(),
      eventRewardsEligible: json['eventRewardsEligible'] == true,
      distanceMeters: _toIntOrNull(json['distanceMeters']),
    );
  }

  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int? _toIntOrNull(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static DateTime? _toDateTime(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
