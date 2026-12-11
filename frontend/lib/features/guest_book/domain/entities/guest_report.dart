/// Satu laporan tamu dari `GET /guests`.
class GuestReport {
  const GuestReport({
    required this.id,
    required this.userId,
    required this.namaTamu,
    required this.nikTamuMasked,
    required this.hubungan,
    required this.tglMulai,
    required this.tglSelesai,
    required this.status,
    required this.statusLabel,
    required this.isActive,
    required this.durasi,
    this.namaPelapor,
    this.blokRumah,
    this.noRumah,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String namaTamu;
  final String nikTamuMasked;
  final String hubungan;
  final DateTime tglMulai;
  final DateTime tglSelesai;
  final String status;
  final String statusLabel;
  final bool isActive;
  final int durasi;
  final String? namaPelapor;
  final String? blokRumah;
  final String? noRumah;
  final DateTime? createdAt;

  bool get isSelesai => !isActive;

  String get alamatPelapor {
    final blok = (blokRumah ?? '').trim();
    final nomor = (noRumah ?? '').trim();

    if (blok.isEmpty && nomor.isEmpty) return 'Alamat belum tersedia';

    return 'Blok ${blok.isEmpty ? '-' : blok} No. ${nomor.isEmpty ? '-' : nomor}';
  }

  String get periode {
    return '${_formatDate(tglMulai)} – ${_formatDate(tglSelesai)}';
  }

  static String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
