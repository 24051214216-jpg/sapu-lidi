import '../entities/aspiration.dart';
import '../repositories/aspiration_repository.dart';

class DeleteAspiration {
  const DeleteAspiration(this._repository);

  final AspirationRepository _repository;

  Future<Aspiration> call(String id) {
    return _repository.deleteAspiration(id);
  }
}
