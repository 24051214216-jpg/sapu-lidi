import '../datasources/inventory_remote_datasource.dart';
import '../../domain/entities/inventory_item.dart';
import '../../domain/entities/loan_request.dart';
import '../../domain/repositories/inventory_repository.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  InventoryRepositoryImpl(this._remoteDataSource);

  final InventoryRemoteDataSource _remoteDataSource;

  @override
  Future<List<InventoryItem>> getInventoryItems({String? kategori}) {
    return _remoteDataSource.getAssets(kategori: kategori);
  }

  @override
  Future<InventoryItem> getAsset(String id) {
    return _remoteDataSource.getAsset(id);
  }

  @override
  Future<List<LoanRequest>> getLoans({String? status}) {
    return _remoteDataSource.getLoans(status: status);
  }

  @override
  Future<LoanRequest> submitLoan({
    required String assetId,
    required int jumlahPinjam,
    required DateTime tanggalMulai,
    required DateTime tanggalSelesai,
  }) {
    return _remoteDataSource.createLoan(
      assetId: assetId,
      jumlahPinjam: jumlahPinjam,
      tanggalMulai: tanggalMulai,
      tanggalSelesai: tanggalSelesai,
    );
  }

  @override
  Future<LoanRequest> updateLoanStatus(String loanId, String status) {
    return _remoteDataSource.updateLoanStatus(loanId, status);
  }
}
