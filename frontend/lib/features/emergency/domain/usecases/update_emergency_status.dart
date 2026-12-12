import '../entities/emergency_report.dart';
import '../repositories/emergency_repository.dart';

class UpdateEmergencyStatus {
  const UpdateEmergencyStatus(this._repository);

  final EmergencyRepository _repository;

  Future<EmergencyReport> call(String sosId, String status) {
    return _repository.updateEmergencyStatus(sosId, status);
  }
}
