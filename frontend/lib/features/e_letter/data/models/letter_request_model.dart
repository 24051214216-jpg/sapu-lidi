import '../../domain/entities/letter_request.dart';

/// Model JSON pengajuan surat. Mewarisi entity agar lapisan presentasi
/// tidak bergantung pada bentuk respons mentah.
class LetterRequestModel extends LetterRequest {
  const LetterRequestModel({
    required super.id,
    required super.kodePengajuan,
    required super.userId,
    required super.jenisSurat,
    required super.keperluan,
    required super.status,
    required super.statusLabel,
    required super.isFinal,
    required super.createdAt,
    super.namaPemohon,
    super.noHpPemohon,
    super.blokRumah,
    super.noRumah,
    super.updatedAt,
    super.hasOfficialPdf,
    super.qrToken,
  });

  factory LetterRequestModel.fromJson(Map<String, dynamic> json) {
    return LetterRequestModel(
      id: (json['id'] ?? '').toString(),
      kodePengajuan: (json['kodePengajuan'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      jenisSurat: (json['jenisSurat'] ?? '').toString(),
      keperluan: (json['keperluan'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      statusLabel:
          (json['statusLabel'] ?? json['status'] ?? 'PENDING').toString(),
      isFinal: json['isFinal'] == true,
      createdAt: _parseDate(json['createdAt']),
      namaPemohon: json['namaPemohon']?.toString(),
      noHpPemohon: json['noHpPemohon']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
      hasOfficialPdf: json['hasOfficialPdf'] == true,
      qrToken: json['qrToken']?.toString(),
    );
  }
}

DateTime _parseDate(Object? value) {
  final parsed = DateTime.tryParse((value ?? '').toString());

  if (parsed == null) {
    throw const FormatException('Tanggal pengajuan surat tidak valid.');
  }

  return parsed;
}
