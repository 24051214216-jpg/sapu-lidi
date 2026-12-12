import '../entities/loan_request.dart';
import '../repositories/inventory_repository.dart';

class GetMyLoans {
  const GetMyLoans(this._repository);

  final InventoryRepository _repository;

  Future<List<LoanRequest>> call({String? status}) {
    return _repository.getLoans(status: status);
  }
}
