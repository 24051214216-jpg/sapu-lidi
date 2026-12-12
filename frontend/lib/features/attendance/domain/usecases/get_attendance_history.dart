import '../entities/attendance_record.dart';
import '../repositories/attendance_repository.dart';

class GetAttendanceHistory {
  const GetAttendanceHistory(this._repository);

  final AttendanceRepository _repository;

  Future<List<AttendanceRecord>> call({String? eventId}) {
    return _repository.getAttendances(eventId: eventId);
  }
}
