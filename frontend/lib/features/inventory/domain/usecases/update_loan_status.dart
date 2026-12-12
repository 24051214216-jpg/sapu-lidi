import '../entities/loan_request.dart';
import '../repositories/inventory_repository.dart';

class UpdateLoanStatus {
  const UpdateLoanStatus(this._repository);

  final InventoryRepository _repository;

  Future<LoanRequest> call(String loanId, String status) {
    return _repository.updateLoanStatus(loanId, status);
  }
}
