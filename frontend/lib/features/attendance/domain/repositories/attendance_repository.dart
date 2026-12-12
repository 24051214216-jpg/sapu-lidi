import 'dart:typed_data';

import '../entities/attendance_record.dart';

/// Kontrak akses data absensi kegiatan.
abstract class AttendanceRepository {
  Future<List<AttendanceRecord>> getAttendances({String? eventId});

  Future<AttendanceRecord> submitAttendance({
    required String eventId,
    required double latitude,
    required double longitude,
    required bool isMocked,
    required Uint8List photoBytes,
    required String photoFilename,
  });

  Future<Uint8List> getAttendancePhoto(String attendanceId);
}
