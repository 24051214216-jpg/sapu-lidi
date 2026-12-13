import '../entities/aspiration.dart';
import '../repositories/aspiration_repository.dart';

class SupportAspiration {
  const SupportAspiration(this._repository);

  final AspirationRepository _repository;

  Future<Aspiration> call(String id) {
    return _repository.supportAspiration(id);
  }
}

class UnsupportAspiration {
  const UnsupportAspiration(this._repository);

  final AspirationRepository _repository;

  Future<Aspiration> call(String id) {
    return _repository.unsupportAspiration(id);
  }
}
