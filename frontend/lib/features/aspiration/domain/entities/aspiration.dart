/// Satu aspirasi warga dari `GET /aspirations`.
class Aspiration {
  const Aspiration({
    required this.id,
    required this.userId,
    required this.judul,
    required this.isi,
    required this.kategori,
    required this.status,
    required this.statusLabel,
    this.gambarUrl,
    this.gambarCaption,
    this.tanggapan,
    this.tanggapanOleh,
    this.namaPengaju,
    this.blokRumah,
    this.noRumah,
    this.supportCount = 0,
    this.commentCount = 0,
    this.viewerSupported = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String judul;
  final String isi;
  final String kategori;
  final String status;
  final String statusLabel;
  final String? gambarUrl;
  final String? gambarCaption;
  final String? tanggapan;
  final String? tanggapanOleh;
  final String? namaPengaju;
  final String? blokRumah;
  final String? noRumah;
  final int supportCount;
  final int commentCount;
  final bool viewerSupported;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isWaiting => status == 'DIAJUKAN';

  bool get isProcessed => status == 'DIPROSES';

  bool get isDone => status == 'SELESAI';

  bool get isRejected => status == 'DITOLAK';
}

/// Komentar pada satu aspirasi.
class AspirationComment {
  const AspirationComment({
    required this.id,
    required this.aspirationId,
    required this.userId,
    required this.isi,
    this.namaKomentator,
    this.blokRumah,
    this.noRumah,
    this.createdAt,
  });

  final String id;
  final String aspirationId;
  final String userId;
  final String isi;
  final String? namaKomentator;
  final String? blokRumah;
  final String? noRumah;
  final DateTime? createdAt;
}

/// Hasil daftar aspirasi beserta statistik server.
class AspirationListResult {
  const AspirationListResult({
    required this.items,
    required this.total,
    required this.diusulkan,
    required this.diproses,
    required this.selesai,
  });

  final List<Aspiration> items;
  final int total;
  final int diusulkan;
  final int diproses;
  final int selesai;
}
