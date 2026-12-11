/// Satu pengajuan surat dari `GET /letters`.
class LetterRequest {
  const LetterRequest({
    required this.id,
    required this.kodePengajuan,
    required this.userId,
    required this.jenisSurat,
    required this.keperluan,
    required this.status,
    required this.statusLabel,
    required this.isFinal,
    required this.createdAt,
    this.namaPemohon,
    this.noHpPemohon,
    this.blokRumah,
    this.noRumah,
    this.updatedAt,
  });

  final String id;

  /// Referensi tampilan, bukan nomor surat resmi.
  final String kodePengajuan;
  final String userId;
  final String jenisSurat;
  final String keperluan;
  final String status;
  final String statusLabel;
  final bool isFinal;
  final DateTime createdAt;
  final String? namaPemohon;
  final String? noHpPemohon;
  final String? blokRumah;
  final String? noRumah;
  final DateTime? updatedAt;

  bool get isPending => status == 'PENDING';

  String get alamatPemohon {
    final blok = (blokRumah ?? '').trim();
    final nomor = (noRumah ?? '').trim();

    if (blok.isEmpty && nomor.isEmpty) return 'Alamat belum tersedia';

    return 'Blok ${blok.isEmpty ? '-' : blok} No. ${nomor.isEmpty ? '-' : nomor}';
  }
}
