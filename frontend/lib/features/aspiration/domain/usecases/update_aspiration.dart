import '../entities/aspiration.dart';
import '../repositories/aspiration_repository.dart';

class UpdateAspiration {
  const UpdateAspiration(this._repository);

  final AspirationRepository _repository;

  Future<Aspiration> call(
    String id, {
    String? judul,
    String? isi,
    String? kategori,
    String? gambarUrl,
    String? gambarCaption,
  }) {
    return _repository.updateAspiration(
      id,
      judul: judul,
      isi: isi,
      kategori: kategori,
      gambarUrl: gambarUrl,
      gambarCaption: gambarCaption,
    );
  }
}
