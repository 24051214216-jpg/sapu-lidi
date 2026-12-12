/// Satu aset inventaris dari `GET /inventory/assets`.
class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.namaAset,
    required this.kategori,
    required this.kondisi,
    required this.stokTotal,
    required this.stokTersedia,
    required this.stokDipinjam,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String namaAset;
  final String kategori;
  final String kondisi;
  final int stokTotal;
  final int stokTersedia;
  final int stokDipinjam;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isAvailable => stokTersedia > 0;

  bool get isLowStock => stokTersedia > 0 && stokTersedia <= 1;

  /// Batas jumlah dalam satu pengajuan mengikuti stok tersedia.
  int get effectiveMaxRequest => stokTersedia;

  /// Kondisi aset dari database ditampilkan lebih ramah.
  String get kondisiLabel {
    final value = kondisi.trim();

    if (value.isEmpty) return 'Belum dicatat';
    if (value == value.toUpperCase()) {
      return value
          .toLowerCase()
          .split(' ')
          .map(
            (word) => word.isEmpty
                ? word
                : '${word[0].toUpperCase()}${word.substring(1)}',
          )
          .join(' ');
    }

    return value;
  }
}
