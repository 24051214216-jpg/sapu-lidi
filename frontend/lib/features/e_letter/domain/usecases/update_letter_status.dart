import '../entities/letter_request.dart';
import '../repositories/e_letter_repository.dart';

class UpdateLetterStatus {
  const UpdateLetterStatus(this._repository);

  final ELetterRepository _repository;

  Future<LetterRequest> call(String letterId, String status) {
    return _repository.updateLetterStatus(letterId, status);
  }
}
