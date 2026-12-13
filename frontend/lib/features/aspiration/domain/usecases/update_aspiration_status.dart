import '../entities/aspiration.dart';
import '../repositories/aspiration_repository.dart';

class UpdateAspirationStatus {
  const UpdateAspirationStatus(this._repository);

  final AspirationRepository _repository;

  Future<Aspiration> call(
    String id,
    String status, {
    String? alasan,
    String? tanggapan,
  }) {
    return _repository.updateAspirationStatus(
      id,
      status,
      alasan: alasan,
      tanggapan: tanggapan,
    );
  }
}
