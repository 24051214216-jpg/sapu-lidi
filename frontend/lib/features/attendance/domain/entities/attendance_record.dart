/// Satu catatan absensi kegiatan dari API.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.userId,
    required this.eventId,
    required this.fotoSelfie,
    this.isMocked = false,
    required this.latitude,
    required this.longitude,
    required this.waktuAbsen,
    this.namaPeserta,
    this.blokRumah,
    this.noRumah,
    this.eventJudul,
    this.eventLokasi,
    this.eventRewardsEligible = false,
    this.distanceMeters,
  });

  final String id;
  final String userId;
  final String eventId;

  /// Nama berkas foto pada private storage (bukan isi/base64 foto).
  final String fotoSelfie;
  final bool isMocked;
  final double latitude;
  final double longitude;

  /// Waktu absensi dari server.
  final DateTime waktuAbsen;
  final String? namaPeserta;
  final String? blokRumah;
  final String? noRumah;
  final String? eventJudul;
  final String? eventLokasi;
  final bool eventRewardsEligible;
  final int? distanceMeters;
}
