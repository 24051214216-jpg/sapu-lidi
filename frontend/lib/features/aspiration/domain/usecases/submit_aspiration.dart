import '../entities/aspiration.dart';
import '../repositories/aspiration_repository.dart';

class SubmitAspiration {
  const SubmitAspiration(this._repository);

  final AspirationRepository _repository;

  Future<Aspiration> call({
    required String judul,
    required String isi,
    required String kategori,
    String? gambarUrl,
    String? gambarCaption,
  }) {
    return _repository.createAspiration(
      judul: judul,
      isi: isi,
      kategori: kategori,
      gambarUrl: gambarUrl,
      gambarCaption: gambarCaption,
    );
  }
}
