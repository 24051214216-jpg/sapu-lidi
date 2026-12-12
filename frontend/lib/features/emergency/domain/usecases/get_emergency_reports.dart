import '../entities/emergency_report.dart';
import '../repositories/emergency_repository.dart';

class GetEmergencyReports {
  const GetEmergencyReports(this._repository);

  final EmergencyRepository _repository;

  Future<List<EmergencyReport>> call({String? status}) {
    return _repository.getEmergencies(status: status);
  }
}
