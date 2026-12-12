import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/inventory_item.dart';
import '../../domain/entities/loan_request.dart';
import '../models/inventory_item_model.dart';
import '../models/loan_request_model.dart';

class InventoryRemoteDataSource {
  InventoryRemoteDataSource(this._dio);

  final Dio _dio;

  /// Katalog aset aktif beserta stok tersedia.
  Future<List<InventoryItem>> getAssets({String? kategori}) async {
    final response = await _dio.get(
      ApiEndpoints.inventoryAssets,
      queryParameters: {
        if (kategori != null && kategori.isNotEmpty) 'kategori': kategori,
      },
    );

    final data = _readData(response.data);
    final assets = data['assets'];

    if (assets is! List) {
      throw const FormatException('Katalog inventaris tidak ditemukan.');
    }

    return assets
        .whereType<Map>()
        .map(
          (item) => InventoryItemModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  /// Detail satu aset aktif.
  Future<InventoryItem> getAsset(String id) async {
    final response = await _dio.get(
      '${ApiEndpoints.inventoryAssets}/$id',
    );

    final data = _readData(response.data);

    return InventoryItemModel.fromJson(
      Map<String, dynamic>.from(data),
    );
  }

  /// Riwayat peminjaman milik warga atau seluruh permohonan untuk pengurus.
  Future<List<LoanRequest>> getLoans({String? status}) async {
    final response = await _dio.get(
      ApiEndpoints.loans,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    final data = _readData(response.data);
    final loans = data['loans'];

    if (loans is! List) {
      throw const FormatException('Daftar peminjaman tidak ditemukan.');
    }

    return loans
        .whereType<Map>()
        .map(
          (item) => LoanRequestModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Future<LoanRequest> createLoan({
    required String assetId,
    required int jumlahPinjam,
    required DateTime tanggalMulai,
    required DateTime tanggalSelesai,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.loans,
      data: {
        'assetId': assetId,
        'jumlahPinjam': jumlahPinjam,
        'tanggalMulai': _formatDate(tanggalMulai),
        'tanggalSelesai': _formatDate(tanggalSelesai),
      },
    );

    final data = _readData(response.data);
    final loan = data['loan'];

    if (loan is! Map) {
      throw const FormatException(
        'Data peminjaman yang disimpan tidak ditemukan.',
      );
    }

    return LoanRequestModel.fromJson(Map<String, dynamic>.from(loan));
  }

  Future<LoanRequest> updateLoanStatus(
    String loanId,
    String status,
  ) async {
    final response = await _dio.patch(
      '${ApiEndpoints.loans}/$loanId/status',
      data: {'status': status},
    );

    final data = _readData(response.data);
    final loan = data['loan'];

    if (loan is! Map) {
      throw const FormatException(
        'Data peminjaman yang diperbarui tidak ditemukan.',
      );
    }

    return LoanRequestModel.fromJson(Map<String, dynamic>.from(loan));
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons inventaris tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data inventaris.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data inventaris tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}

String _formatDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return '${date.year}-$month-$day';
}
