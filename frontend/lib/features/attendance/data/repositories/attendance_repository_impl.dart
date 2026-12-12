import 'dart:typed_data';

import '../datasources/attendance_remote_datasource.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/repositories/attendance_repository.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(this._remoteDataSource);

  final AttendanceRemoteDataSource _remoteDataSource;

  @override
  Future<List<AttendanceRecord>> getAttendances({String? eventId}) {
    return _remoteDataSource.getAttendances(eventId: eventId);
  }

  @override
  Future<AttendanceRecord> submitAttendance({
    required String eventId,
    required double latitude,
    required double longitude,
    required bool isMocked,
    required Uint8List photoBytes,
    required String photoFilename,
  }) {
    return _remoteDataSource.createAttendance(
      eventId: eventId,
      latitude: latitude,
      longitude: longitude,
      isMocked: isMocked,
      photoBytes: photoBytes,
      photoFilename: photoFilename,
    );
  }

  @override
  Future<Uint8List> getAttendancePhoto(String attendanceId) {
    return _remoteDataSource.getAttendancePhoto(attendanceId);
  }
}
