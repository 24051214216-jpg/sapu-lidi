/// Satu kontak darurat lingkungan dari data pengguna server.
class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.nama,
    required this.noHp,
    required this.role,
    required this.roleLabel,
    this.blokRumah,
    this.noRumah,
  });

  final String id;
  final String nama;
  final String noHp;
  final String role;
  final String roleLabel;
  final String? blokRumah;
  final String? noRumah;
}
