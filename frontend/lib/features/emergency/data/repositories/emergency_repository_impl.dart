import '../datasources/emergency_remote_datasource.dart';
import '../../domain/entities/emergency_contact.dart';
import '../../domain/entities/emergency_report.dart';
import '../../domain/repositories/emergency_repository.dart';

class EmergencyRepositoryImpl implements EmergencyRepository {
  EmergencyRepositoryImpl(this._remoteDataSource);

  final EmergencyRemoteDataSource _remoteDataSource;

  @override
  Future<List<EmergencyReport>> getEmergencies({String? status}) {
    return _remoteDataSource.getEmergencies(status: status);
  }

  @override
  Future<List<EmergencyContact>> getContacts() {
    return _remoteDataSource.getContacts();
  }

  @override
  Future<EmergencyReport> submitEmergency({
    required String kategori,
    required double latitude,
    required double longitude,
  }) {
    return _remoteDataSource.createEmergency(
      kategori: kategori,
      latitude: latitude,
      longitude: longitude,
    );
  }

  @override
  Future<EmergencyReport> updateEmergencyStatus(String sosId, String status) {
    return _remoteDataSource.updateEmergencyStatus(sosId, status);
  }
}
