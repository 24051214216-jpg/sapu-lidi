import 'package:sapu_lidi/features/aspiration/domain/entities/aspiration.dart';

/// Model JSON aspirasi dan komentar dari API.
class AspirationModel {
  static Aspiration fromJson(Map<String, dynamic> json) {
    return Aspiration(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      judul: json['judul']?.toString() ?? '',
      isi: json['isi']?.toString() ?? '',
      kategori: json['kategori']?.toString() ?? '',
      status: json['status']?.toString() ?? 'DIAJUKAN',
      statusLabel: json['statusLabel']?.toString() ?? '',
      gambarUrl: json['gambarUrl']?.toString(),
      gambarCaption: json['gambarCaption']?.toString(),
      tanggapan: json['tanggapan']?.toString(),
      tanggapanOleh: json['tanggapanOleh']?.toString(),
      namaPengaju: json['namaPengaju']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      supportCount: _toInt(json['supportCount']),
      commentCount: _toInt(json['commentCount']),
      viewerSupported: json['viewerSupported'] == true,
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
    );
  }

  static AspirationComment commentFromJson(Map<String, dynamic> json) {
    return AspirationComment(
      id: json['id']?.toString() ?? '',
      aspirationId: json['aspirationId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      isi: json['isi']?.toString() ?? '',
      namaKomentator: json['namaKomentator']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      createdAt: _toDateTime(json['createdAt']),
    );
  }

  static int _toInt(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _toDateTime(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
