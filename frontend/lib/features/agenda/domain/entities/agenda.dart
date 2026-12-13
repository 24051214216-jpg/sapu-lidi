/// Satu kegiatan agenda dari `GET /events`.
class AgendaEvent {
  const AgendaEvent({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.lokasi,
    required this.mulaiAt,
    required this.selesaiAt,
    this.latitude,
    this.longitude,
    required this.status,
    required this.statusLabel,
    this.isAttendanceOpen = false,
    this.rewardsEligible = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String judul;
  final String deskripsi;
  final String lokasi;
  final DateTime mulaiAt;
  final DateTime selesaiAt;
  final double? latitude;
  final double? longitude;
  final String status;
  final String statusLabel;
  final bool isAttendanceOpen;
  final bool rewardsEligible;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasLocation => latitude != null && longitude != null;

  bool get isUpcoming => status == 'AKAN_DATANG';

  bool get isOngoing => status == 'BERLANGSUNG';

  bool get isDone => status == 'SELESAI';
}
