import '../../domain/entities/emergency_contact.dart';

/// Model JSON kontak darurat.
class EmergencyContactModel extends EmergencyContact {
  const EmergencyContactModel({
    required super.id,
    required super.nama,
    required super.noHp,
    required super.role,
    required super.roleLabel,
    super.blokRumah,
    super.noRumah,
  });

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) {
    return EmergencyContactModel(
      id: (json['id'] ?? '').toString(),
      nama: (json['nama'] ?? '').toString(),
      noHp: (json['noHp'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      roleLabel: (json['roleLabel'] ?? json['role'] ?? '').toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
    );
  }
}
