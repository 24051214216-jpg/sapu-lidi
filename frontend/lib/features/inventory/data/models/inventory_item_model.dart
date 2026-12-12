import '../../domain/entities/inventory_item.dart';

/// Model JSON aset inventaris.
class InventoryItemModel extends InventoryItem {
  const InventoryItemModel({
    required super.id,
    required super.namaAset,
    required super.kategori,
    required super.kondisi,
    required super.stokTotal,
    required super.stokTersedia,
    required super.stokDipinjam,
    super.createdAt,
    super.updatedAt,
  });

  factory InventoryItemModel.fromJson(Map<String, dynamic> json) {
    final total = _intValue(json['stokTotal']);
    final available = _intValue(json['stokTersedia']);
    final borrowed = json['stokDipinjam'] == null
        ? (total - available > 0 ? total - available : 0)
        : _intValue(json['stokDipinjam']);

    return InventoryItemModel(
      id: (json['id'] ?? '').toString(),
      namaAset: (json['namaAset'] ?? '').toString(),
      kategori: (json['kategori'] ?? 'Lainnya').toString(),
      kondisi: (json['kondisi'] ?? '').toString(),
      stokTotal: total,
      stokTersedia: available,
      stokDipinjam: borrowed,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }
}

int _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();

  return int.tryParse((value ?? '').toString()) ?? 0;
}
