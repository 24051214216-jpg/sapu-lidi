import '../../domain/entities/letter_type.dart';

/// Model JSON katalog jenis surat.
class LetterTypeModel extends LetterType {
  const LetterTypeModel({
    required super.jenisSurat,
    required super.deskripsi,
  });

  factory LetterTypeModel.fromJson(Map<String, dynamic> json) {
    return LetterTypeModel(
      jenisSurat: (json['jenisSurat'] ?? '').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
    );
  }
}
