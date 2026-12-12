import '../entities/emergency_report.dart';
import '../repositories/emergency_repository.dart';

class SubmitEmergencyReport {
  const SubmitEmergencyReport(this._repository);

  final EmergencyRepository _repository;

  Future<EmergencyReport> call({
    required String kategori,
    required double latitude,
    required double longitude,
  }) {
    return _repository.submitEmergency(
      kategori: kategori,
      latitude: latitude,
      longitude: longitude,
    );
  }
}
