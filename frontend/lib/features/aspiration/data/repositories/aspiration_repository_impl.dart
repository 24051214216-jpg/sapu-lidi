import '../datasources/aspiration_remote_datasource.dart';
import '../../domain/entities/aspiration.dart';
import '../../domain/repositories/aspiration_repository.dart';

class AspirationRepositoryImpl implements AspirationRepository {
  AspirationRepositoryImpl(this._remoteDataSource);

  final AspirationRemoteDataSource _remoteDataSource;

  @override
  Future<AspirationListResult> getAspirations({
    String? kategori,
    String? status,
    String? q,
    bool? mineOnly,
    int? limit,
    int? offset,
  }) {
    return _remoteDataSource.getAspirations(
      kategori: kategori,
      status: status,
      q: q,
      mineOnly: mineOnly,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<({Aspiration aspiration, List<AspirationComment> comments})>
      getAspirationDetail(String id) {
    return _remoteDataSource.getAspirationDetail(id);
  }

  @override
  Future<Aspiration> createAspiration({
    required String judul,
    required String isi,
    required String kategori,
    String? gambarUrl,
    String? gambarCaption,
  }) {
    return _remoteDataSource.createAspiration(
      judul: judul,
      isi: isi,
      kategori: kategori,
      gambarUrl: gambarUrl,
      gambarCaption: gambarCaption,
    );
  }

  @override
  Future<Aspiration> updateAspiration(
    String id, {
    String? judul,
    String? isi,
    String? kategori,
    String? gambarUrl,
    String? gambarCaption,
  }) {
    return _remoteDataSource.updateAspiration(
      id,
      judul: judul,
      isi: isi,
      kategori: kategori,
      gambarUrl: gambarUrl,
      gambarCaption: gambarCaption,
    );
  }

  @override
  Future<Aspiration> deleteAspiration(String id) {
    return _remoteDataSource.deleteAspiration(id);
  }

  @override
  Future<Aspiration> supportAspiration(String id) {
    return _remoteDataSource.supportAspiration(id);
  }

  @override
  Future<Aspiration> unsupportAspiration(String id) {
    return _remoteDataSource.unsupportAspiration(id);
  }

  @override
  Future<AspirationComment> addComment(String id, String isi) {
    return _remoteDataSource.addComment(id, isi);
  }

  @override
  Future<Aspiration> updateAspirationStatus(
    String id,
    String status, {
    String? alasan,
    String? tanggapan,
  }) {
    return _remoteDataSource.updateAspirationStatus(
      id,
      status,
      alasan: alasan,
      tanggapan: tanggapan,
    );
  }
}
