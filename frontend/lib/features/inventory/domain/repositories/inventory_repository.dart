import '../entities/inventory_item.dart';
import '../entities/loan_request.dart';

/// Kontrak akses data inventaris dan peminjaman.
abstract class InventoryRepository {
  Future<List<InventoryItem>> getInventoryItems({String? kategori});

  Future<InventoryItem> getAsset(String id);

  Future<List<LoanRequest>> getLoans({String? status});

  Future<LoanRequest> submitLoan({
    required String assetId,
    required int jumlahPinjam,
    required DateTime tanggalMulai,
    required DateTime tanggalSelesai,
  });

  Future<LoanRequest> updateLoanStatus(String loanId, String status);
}
