import '../entities/emergency_contact.dart';
import '../entities/emergency_report.dart';

/// Kontrak akses data laporan SOS.
abstract class EmergencyRepository {
  Future<List<EmergencyReport>> getEmergencies({String? status});

  Future<List<EmergencyContact>> getContacts();

  Future<EmergencyReport> submitEmergency({
    required String kategori,
    required double latitude,
    required double longitude,
  });

  Future<EmergencyReport> updateEmergencyStatus(String sosId, String status);
}
