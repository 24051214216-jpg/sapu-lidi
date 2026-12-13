import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/rewards/data/datasources/reward_remote_datasource.dart';

const _attendanceId = '61111111-1111-4111-8111-111111111901';
const _contributionId = '71111111-1111-4111-8111-111111111901';

Map<String, dynamic> _contributionJson({
  String status = 'PENDING',
  String statusLabel = 'Menunggu verifikasi',
  int pointsAwarded = 0,
}) {
  return {
    'id': _contributionId,
    'attendanceId': _attendanceId,
    'userId': '11111111-1111-4111-8111-111111111111',
    'eventId': '51111111-1111-4111-8111-111111111104',
    'status': status,
    'statusLabel': statusLabel,
    'pointsAwarded': pointsAwarded,
    'decisionReason': null,
    'verifiedBy': null,
    'namaVerifikator': null,
    'verifiedAt': null,
    'createdAt': '2026-12-12T08:06:00.000Z',
    'updatedAt': '2026-12-12T08:06:00.000Z',
    'waktuAbsen': '2026-12-12T08:05:00.000Z',
    'isMocked': false,
    'namaWarga': 'Budi Santoso (Demo)',
    'eventJudul': 'Kerja Bakti Hari Ini (Demo)',
    'eventRewardsEligible': true,
  };
}

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late RewardRemoteDataSource dataSource;

  setUp(() {
    adapter = _FakeHttpClientAdapter();
    dio = Dio(
      BaseOptions(
        baseUrl: 'https://sapulidi.test/api/v1',
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
    dio.httpClientAdapter = adapter;
    dataSource = RewardRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('getMyRewards membaca ringkasan, riwayat, dan ledger', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'summary': {
          'totalPoints': 2,
          'verifiedCount': 1,
          'pendingCount': 1,
          'rejectedCount': 0,
          'badges': <dynamic>[],
        },
        'contributions': [_contributionJson()],
        'ledger': <dynamic>[],
      },
    });

    final rewards = await dataSource.getMyRewards();

    expect(adapter.requests.single.path, '/rewards/me');
    expect(rewards.summary.totalPoints, 2);
    expect(rewards.summary.verifiedCount, 1);
    expect(rewards.contributions.single.id, _contributionId);
    expect(rewards.contributions.single.eventRewardsEligible, isTrue);
  });

  test('createContribution mengirim attendanceId ke endpoint kontribusi',
      () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'contribution': _contributionJson(),
        'created': true,
      },
    });

    final contribution = await dataSource.createContribution(_attendanceId);

    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/rewards/contributions');
    expect(adapter.requests.single.data, {'attendanceId': _attendanceId});
    expect(contribution.status, 'PENDING');
  });

  test('verifyContribution mengirim status dan alasan penolakan', () async {
    adapter.enqueue({
      'success': true,
      'data': {
        'contribution': _contributionJson(
          status: 'REJECTED',
          statusLabel: 'Ditolak',
        ),
        'awardedBadges': <dynamic>[],
      },
    });

    final contribution = await dataSource.verifyContribution(
      _contributionId,
      'REJECTED',
      reason: 'Bukti kerja fisik tidak cukup.',
    );

    expect(adapter.requests.single.method, 'PATCH');
    expect(
      adapter.requests.single.path,
      '/rewards/contributions/$_contributionId/verify',
    );
    expect(adapter.requests.single.data, {
      'status': 'REJECTED',
      'reason': 'Bukti kerja fisik tidak cukup.',
    });
    expect(contribution.status, 'REJECTED');
  });
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final List<dynamic> _responses = [];

  void enqueue(dynamic response) {
    _responses.add(response);
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    if (_responses.isEmpty) {
      throw StateError('Tidak ada response tiruan yang disiapkan.');
    }

    return ResponseBody.fromString(
      jsonEncode(_responses.removeAt(0)),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
