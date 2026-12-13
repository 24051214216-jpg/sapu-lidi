import '../entities/aspiration.dart';
import '../repositories/aspiration_repository.dart';

class GetAspirations {
  const GetAspirations(this._repository);

  final AspirationRepository _repository;

  Future<AspirationListResult> call({
    String? kategori,
    String? status,
    String? q,
    bool? mineOnly,
    int? limit,
    int? offset,
  }) {
    return _repository.getAspirations(
      kategori: kategori,
      status: status,
      q: q,
      mineOnly: mineOnly,
      limit: limit,
      offset: offset,
    );
  }
}
