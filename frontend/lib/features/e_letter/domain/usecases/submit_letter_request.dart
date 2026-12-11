import '../entities/letter_request.dart';
import '../repositories/e_letter_repository.dart';

class SubmitLetterRequest {
  const SubmitLetterRequest(this._repository);

  final ELetterRepository _repository;

  Future<LetterRequest> call({
    required String jenisSurat,
    required String keperluan,
  }) {
    return _repository.submitLetterRequest(
      jenisSurat: jenisSurat,
      keperluan: keperluan,
    );
  }
}
