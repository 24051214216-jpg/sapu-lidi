import '../entities/letter_request.dart';
import '../repositories/e_letter_repository.dart';

class GetLetterDetail {
  const GetLetterDetail(this._repository);

  final ELetterRepository _repository;

  Future<LetterRequest> call(String letterId) {
    return _repository.getLetterDetail(letterId);
  }
}
