import '../datasources/letter_remote_datasource.dart';
import '../../domain/entities/letter_request.dart';
import '../../domain/entities/letter_type.dart';
import '../../domain/repositories/e_letter_repository.dart';

class ELetterRepositoryImpl implements ELetterRepository {
  ELetterRepositoryImpl(this._remoteDataSource);

  final LetterRemoteDataSource _remoteDataSource;

  @override
  Future<List<LetterType>> getLetterTypes() {
    return _remoteDataSource.getLetterTypes();
  }

  @override
  Future<List<LetterRequest>> getLetterHistory({String? status}) {
    return _remoteDataSource.getLetters(status: status);
  }

  @override
  Future<LetterRequest> getLetterDetail(String letterId) {
    return _remoteDataSource.getLetterDetail(letterId);
  }

  @override
  Future<LetterRequest> submitLetterRequest({
    required String jenisSurat,
    required String keperluan,
  }) {
    return _remoteDataSource.createLetter(
      jenisSurat: jenisSurat,
      keperluan: keperluan,
    );
  }

  @override
  Future<LetterRequest> updateLetterStatus(String letterId, String status) {
    return _remoteDataSource.updateLetterStatus(letterId, status);
  }
}
