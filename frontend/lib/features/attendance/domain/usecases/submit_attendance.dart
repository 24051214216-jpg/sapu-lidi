import 'dart:typed_data';

import '../entities/attendance_record.dart';
import '../repositories/attendance_repository.dart';

class SubmitAttendance {
  const SubmitAttendance(this._repository);

  final AttendanceRepository _repository;

  Future<AttendanceRecord> call({
    required String eventId,
    required double latitude,
    required double longitude,
    required bool isMocked,
    required Uint8List photoBytes,
    required String photoFilename,
  }) {
    return _repository.submitAttendance(
      eventId: eventId,
      latitude: latitude,
      longitude: longitude,
      isMocked: isMocked,
      photoBytes: photoBytes,
      photoFilename: photoFilename,
    );
  }
}
