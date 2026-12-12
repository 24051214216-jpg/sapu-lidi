import '../entities/loan_request.dart';
import '../repositories/inventory_repository.dart';

class SubmitLoan {
  const SubmitLoan(this._repository);

  final InventoryRepository _repository;

  Future<LoanRequest> call({
    required String assetId,
    required int jumlahPinjam,
    required DateTime tanggalMulai,
    required DateTime tanggalSelesai,
  }) {
    return _repository.submitLoan(
      assetId: assetId,
      jumlahPinjam: jumlahPinjam,
      tanggalMulai: tanggalMulai,
      tanggalSelesai: tanggalSelesai,
    );
  }
}
