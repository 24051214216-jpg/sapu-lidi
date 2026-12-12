/// Satu laporan SOS dari `GET /emergencies`.
class EmergencyReport {
  const EmergencyReport({
    required this.id,
    required this.userId,
    required this.kategori,
    required this.latitude,
    required this.longitude,
    required this.status,
    required this.statusLabel,
    this.isFinal = false,
    this.namaPelapor,
    this.noHpPemohon,
    this.blokRumah,
    this.noRumah,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String kategori;
  final double latitude;
  final double longitude;
  final String status;
  final String statusLabel;
  final bool isFinal;
  final String? namaPelapor;
  final String? noHpPemohon;
  final String? blokRumah;
  final String? noRumah;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isWaiting => status == 'MENUNGGU';

  bool get isProcessed => status == 'DIPROSES';

  bool get isDone => status == 'SELESAI';

  /// Status berikutnya yang diizinkan dari status saat ini.
  String? get nextStatus {
    switch (status) {
      case 'MENUNGGU':
        return 'DIPROSES';
      case 'DIPROSES':
        return 'SELESAI';
      default:
        return null;
    }
  }
}
