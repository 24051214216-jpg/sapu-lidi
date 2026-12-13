import '../entities/aspiration.dart';
import '../repositories/aspiration_repository.dart';

class AddAspirationComment {
  const AddAspirationComment(this._repository);

  final AspirationRepository _repository;

  Future<AspirationComment> call(String id, String isi) {
    return _repository.addComment(id, isi);
  }
}
