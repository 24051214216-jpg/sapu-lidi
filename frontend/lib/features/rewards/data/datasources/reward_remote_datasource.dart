import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../models/reward_model.dart';

class RewardRemoteDataSource {
  RewardRemoteDataSource(this._dio);

  final Dio _dio;

  /// Ringkasan, riwayat kontribusi, dan ledger milik pengguna yang login.
  Future<MyRewards> getMyRewards() async {
    final response = await _dio.get(ApiEndpoints.myRewards);
    final data = _readData(response.data);

    return MyRewards.fromJson(data);
  }

  /// Ringkasan publik warga (nama,total poin,badge,dan kegiatan terverifikasi).
  Future<List<PublicRewardSummary>> getPublicSummaries() async {
    final response = await _dio.get(ApiEndpoints.publicRewards);
    final data = _readData(response.data);
    final summaries = data['summaries'];

    if (summaries is! List) {
      throw const FormatException('Ringkasan Rewards tidak ditemukan.');
    }

    return summaries
        .whereType<Map>()
        .map(
          (item) =>
              PublicRewardSummary.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  /// Antrean kontribusi menunggu verifikasi (khusus Ketua RT pada MVP).
  Future<List<RewardContribution>> getPendingContributions() async {
    final response = await _dio.get(ApiEndpoints.pendingRewards);
    final data = _readData(response.data);
    final contributions = data['contributions'];

    if (contributions is! List) {
      throw const FormatException('Antrean Rewards tidak ditemukan.');
    }

    return contributions
        .whereType<Map>()
        .map(
          (item) =>
              RewardContribution.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  /// Membuat pengajuan kontribusi idempotent dari satu Attendance.
  Future<RewardContribution> createContribution(String attendanceId) async {
    final response = await _dio.post(
      ApiEndpoints.rewardContributions,
      data: {'attendanceId': attendanceId},
    );
    final data = _readData(response.data);
    final contribution = data['contribution'];

    if (contribution is! Map) {
      throw const FormatException(
        'Data pengajuan kontribusi tidak ditemukan.',
      );
    }

    return RewardContribution.fromJson(
      Map<String, dynamic>.from(contribution),
    );
  }

  /// Keputusan Ketua RT atas satu pengajuan kontribusi.
  Future<RewardContribution> verifyContribution(
    String contributionId,
    String status, {
    String? reason,
  }) async {
    final response = await _dio.patch(
      '${ApiEndpoints.rewardContributions}/$contributionId/verify',
      data: {
        'status': status,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    final data = _readData(response.data);
    final contribution = data['contribution'];

    if (contribution is! Map) {
      throw const FormatException('Data kontribusi tidak ditemukan.');
    }

    return RewardContribution.fromJson(
      Map<String, dynamic>.from(contribution),
    );
  }

  Map<String, dynamic> _readData(Object? body) {
    if (body is! Map) {
      throw const FormatException('Format respons Rewards tidak valid.');
    }

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memproses data Rewards.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw const FormatException('Data Rewards tidak ditemukan.');
    }

    return Map<String, dynamic>.from(data);
  }
}
