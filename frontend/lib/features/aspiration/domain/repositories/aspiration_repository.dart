import '../entities/aspiration.dart';

/// Kontrak akses data aspirasi warga.
abstract class AspirationRepository {
  Future<AspirationListResult> getAspirations({
    String? kategori,
    String? status,
    String? q,
    bool? mineOnly,
    int? limit,
    int? offset,
  });

  Future<({Aspiration aspiration, List<AspirationComment> comments})>
      getAspirationDetail(String id);

  Future<Aspiration> createAspiration({
    required String judul,
    required String isi,
    required String kategori,
    String? gambarUrl,
    String? gambarCaption,
  });

  Future<Aspiration> updateAspiration(
    String id, {
    String? judul,
    String? isi,
    String? kategori,
    String? gambarUrl,
    String? gambarCaption,
  });

  Future<Aspiration> deleteAspiration(String id);

  Future<Aspiration> supportAspiration(String id);

  Future<Aspiration> unsupportAspiration(String id);

  Future<AspirationComment> addComment(String id, String isi);

  Future<Aspiration> updateAspirationStatus(
    String id,
    String status, {
    String? alasan,
    String? tanggapan,
  });
}
