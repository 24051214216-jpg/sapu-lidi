import '../entities/letter_request.dart';
import '../entities/letter_type.dart';

/// Kontrak akses data E-Surat. Implementasi nyata ada di lapisan data.
abstract class ELetterRepository {
  Future<List<LetterType>> getLetterTypes();

  Future<List<LetterRequest>> getLetterHistory({String? status});

  Future<LetterRequest> getLetterDetail(String letterId);

  Future<LetterRequest> submitLetterRequest({
    required String jenisSurat,
    required String keperluan,
  });

  Future<LetterRequest> updateLetterStatus(String letterId, String status);
}
