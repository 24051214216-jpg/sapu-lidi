import '../entities/letter_type.dart';
import '../repositories/e_letter_repository.dart';

class GetLetterTypes {
  const GetLetterTypes(this._repository);

  final ELetterRepository _repository;

  Future<List<LetterType>> call() {
    return _repository.getLetterTypes();
  }
}
