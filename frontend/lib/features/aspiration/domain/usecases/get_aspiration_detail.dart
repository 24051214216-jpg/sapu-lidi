import '../entities/aspiration.dart';
import '../repositories/aspiration_repository.dart';

class GetAspirationDetail {
  const GetAspirationDetail(this._repository);

  final AspirationRepository _repository;

  Future<({Aspiration aspiration, List<AspirationComment> comments})> call(
    String id,
  ) {
    return _repository.getAspirationDetail(id);
  }
}
