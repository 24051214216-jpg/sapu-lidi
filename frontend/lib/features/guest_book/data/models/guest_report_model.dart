import '../../domain/entities/guest_report.dart';

/// Model JSON laporan tamu. Mewarisi entity agar lapisan presentasi
/// tidak bergantung pada bentuk respons mentah.
class GuestReportModel extends GuestReport {
  const GuestReportModel({
    required super.id,
    required super.userId,
    required super.namaTamu,
    required super.nikTamuMasked,
    required super.hubungan,
    required super.tglMulai,
    required super.tglSelesai,
    required super.status,
    required super.statusLabel,
    required super.isActive,
    required super.durasi,
    super.namaPelapor,
    super.blokRumah,
    super.noRumah,
    super.createdAt,
  });

  factory GuestReportModel.fromJson(Map<String, dynamic> json) {
    return GuestReportModel(
      id: (json['id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      namaTamu: (json['namaTamu'] ?? '').toString(),
      nikTamuMasked: (json['nikTamuMasked'] ?? '').toString(),
      hubungan: (json['hubungan'] ?? '').toString(),
      tglMulai: _parseDate(json['tglMulai']),
      tglSelesai: _parseDate(json['tglSelesai']),
      status: (json['status'] ?? '').toString(),
      statusLabel: (json['statusLabel'] ?? json['status'] ?? '').toString(),
      isActive: json['isActive'] == true,
      durasi: _toInt(json['durasi']),
      namaPelapor: json['namaPelapor']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }
}

DateTime _parseDate(Object? value) {
  final parsed = DateTime.tryParse((value ?? '').toString());

  if (parsed == null) {
    throw const FormatException('Tanggal tamu tidak valid.');
  }

  return parsed;
}

int _toInt(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
