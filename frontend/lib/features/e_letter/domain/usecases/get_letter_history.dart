import '../entities/letter_request.dart';
import '../repositories/e_letter_repository.dart';

class GetLetterHistory {
  const GetLetterHistory(this._repository);

  final ELetterRepository _repository;

  Future<List<LetterRequest>> call({String? status}) {
    return _repository.getLetterHistory(status: status);
  }
}
