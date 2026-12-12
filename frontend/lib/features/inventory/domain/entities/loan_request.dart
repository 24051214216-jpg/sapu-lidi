/// Satu permohonan peminjaman dari `GET /loans`.
class LoanRequest {
  const LoanRequest({
    required this.id,
    required this.assetId,
    required this.userId,
    required this.jumlahPinjam,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.durasi,
    required this.status,
    required this.statusLabel,
    required this.isFinal,
    required this.createdAt,
    this.assetNama,
    this.assetKategori,
    this.namaPemohon,
    this.noHpPemohon,
    this.blokRumah,
    this.noRumah,
    this.updatedAt,
  });

  final String id;
  final String assetId;
  final String userId;
  final int jumlahPinjam;
  final DateTime tanggalMulai;
  final DateTime tanggalSelesai;
  final int durasi;
  final String status;
  final String statusLabel;
  final bool isFinal;
  final DateTime createdAt;
  final String? assetNama;
  final String? assetKategori;
  final String? namaPemohon;
  final String? noHpPemohon;
  final String? blokRumah;
  final String? noRumah;
  final DateTime? updatedAt;

  bool get isPending => status == 'DIAJUKAN';

  bool get isApproved => status == 'DISETUJUI';

  bool get canBeManaged => isPending || isApproved;

  String get alamatPemohon {
    final blok = (blokRumah ?? '').trim();
    final nomor = (noRumah ?? '').trim();

    if (blok.isEmpty && nomor.isEmpty) return 'Alamat belum tersedia';

    return 'Blok ${blok.isEmpty ? '-' : blok} No. ${nomor.isEmpty ? '-' : nomor}';
  }
}
