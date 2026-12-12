import '../entities/inventory_item.dart';
import '../repositories/inventory_repository.dart';

class GetInventoryDetail {
  const GetInventoryDetail(this._repository);

  final InventoryRepository _repository;

  Future<InventoryItem> call(String id) {
    return _repository.getAsset(id);
  }
}
