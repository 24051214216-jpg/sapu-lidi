import '../../domain/entities/loan_request.dart';

/// Model JSON permohonan peminjaman.
class LoanRequestModel extends LoanRequest {
  const LoanRequestModel({
    required super.id,
    required super.assetId,
    required super.userId,
    required super.jumlahPinjam,
    required super.tanggalMulai,
    required super.tanggalSelesai,
    required super.durasi,
    required super.status,
    required super.statusLabel,
    required super.isFinal,
    required super.createdAt,
    super.assetNama,
    super.assetKategori,
    super.namaPemohon,
    super.noHpPemohon,
    super.blokRumah,
    super.noRumah,
    super.updatedAt,
  });

  factory LoanRequestModel.fromJson(Map<String, dynamic> json) {
    final start = _parseDateOnly(json['tanggalMulai']);
    final end = _parseDateOnly(json['tanggalSelesai']);
    final duration = _intValue(json['durasi']);
    final fallbackDuration = end.difference(start).inDays + 1;

    return LoanRequestModel(
      id: (json['id'] ?? '').toString(),
      assetId: (json['assetId'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      jumlahPinjam: _intValue(json['jumlahPinjam']),
      tanggalMulai: start,
      tanggalSelesai: end,
      durasi: duration > 0 ? duration : fallbackDuration,
      status: (json['status'] ?? 'DIAJUKAN').toString(),
      statusLabel:
          (json['statusLabel'] ?? json['status'] ?? 'DIAJUKAN').toString(),
      isFinal: json['isFinal'] == true,
      assetNama: json['assetNama']?.toString(),
      assetKategori: json['assetKategori']?.toString(),
      namaPemohon: json['namaPemohon']?.toString(),
      noHpPemohon: json['noHpPemohon']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      createdAt: _parseDateOnly(json['createdAt']),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }
}

DateTime _parseDateOnly(Object? value) {
  final text = (value ?? '').toString();
  final parsed = DateTime.tryParse(text);

  if (parsed == null) {
    throw const FormatException('Tanggal peminjaman tidak valid.');
  }

  return parsed;
}

int _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();

  return int.tryParse((value ?? '').toString()) ?? 0;
}
