import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sapu_lidi/features/attendance/data/datasources/attendance_remote_datasource.dart';
import 'package:sapu_lidi/features/attendance/domain/entities/attendance_record.dart';
import 'package:sapu_lidi/features/rewards/data/datasources/reward_remote_datasource.dart';
import 'package:sapu_lidi/features/rewards/data/models/reward_model.dart';
import 'package:sapu_lidi/features/rewards/presentation/pages/rewards_page.dart';

const _attendanceId = '61111111-1111-4111-8111-111111111901';
const _unsubmittedAttendanceId = '61111111-1111-4111-8111-111111111902';
const _pendingId = '71111111-1111-4111-8111-111111111902';

RewardContribution _contribution({
  String id = '71111111-1111-4111-8111-111111111901',
  String status = 'VERIFIED',
  String statusLabel = 'Terverifikasi',
  int pointsAwarded = 2,
  String attendanceId = _attendanceId,
}) {
  return RewardContribution(
    id: id,
    attendanceId: attendanceId,
    userId: '11111111-1111-4111-8111-111111111111',
    eventId: '51111111-1111-4111-8111-111111111104',
    status: status,
    statusLabel: statusLabel,
    pointsAwarded: pointsAwarded,
    namaWarga: 'Budi Santoso (Demo)',
    eventJudul: 'Kerja Bakti Hari Ini (Demo)',
    waktuAbsen: DateTime(2026, 12, 12, 8, 5),
    createdAt: DateTime(2026, 12, 12, 8, 6),
    eventRewardsEligible: true,
  );
}

class _FakeRewardDataSource extends RewardRemoteDataSource {
  _FakeRewardDataSource() : super(Dio(BaseOptions()));

  final List<String> verifyCalls = [];
  final List<String> createdAttendanceIds = [];

  MyRewards get _myRewards => MyRewards(
        summary: const RewardSummary(
          totalPoints: 10,
          verifiedCount: 5,
          pendingCount: 1,
          rejectedCount: 0,
          badges: [
            RewardBadge(
              key: 'RELAWAN_AKTIF',
              label: 'Relawan Aktif',
              description: '5 kegiatan layak terverifikasi',
            ),
          ],
        ),
        contributions: [
          _contribution(),
          _contribution(
            id: _pendingId,
            status: 'PENDING',
            statusLabel: 'Menunggu verifikasi',
            pointsAwarded: 0,
          ),
        ],
        ledger: [
          RewardLedgerEntry(
            id: 'ledger-1',
            contributionId: '71111111-1111-4111-8111-111111111901',
            userId: '11111111-1111-4111-8111-111111111111',
            eventId: '51111111-1111-4111-8111-111111111104',
            entryType: 'EARNED',
            points: 2,
            description: 'Kontribusi gotong royong: Kerja Bakti Hari Ini',
            eventJudul: 'Kerja Bakti Hari Ini (Demo)',
            createdAt: DateTime(2026, 12, 12, 9),
          ),
        ],
      );

  @override
  Future<MyRewards> getMyRewards() async => _myRewards;

  @override
  Future<List<PublicRewardSummary>> getPublicSummaries() async {
    return const [
      PublicRewardSummary(
        userId: '11111111-1111-4111-8111-111111111111',
        nama: 'Budi Santoso (Demo)',
        totalPoints: 10,
        verifiedCount: 5,
        badges: [
          RewardBadge(
            key: 'RELAWAN_AKTIF',
            label: 'Relawan Aktif',
            description: '5 kegiatan layak terverifikasi',
          ),
        ],
      ),
    ];
  }

  @override
  Future<List<RewardContribution>> getPendingContributions() async {
    return [
      _contribution(
        id: _pendingId,
        status: 'PENDING',
        statusLabel: 'Menunggu verifikasi',
        pointsAwarded: 0,
      ),
    ];
  }

  @override
  Future<RewardContribution> createContribution(String attendanceId) async {
    createdAttendanceIds.add(attendanceId);
    return _contribution(
      id: _pendingId,
      status: 'PENDING',
      statusLabel: 'Menunggu verifikasi',
      pointsAwarded: 0,
      attendanceId: attendanceId,
    );
  }

  @override
  Future<RewardContribution> verifyContribution(
    String contributionId,
    String status, {
    String? reason,
  }) async {
    verifyCalls.add('$contributionId:$status:${reason ?? ''}');
    return _contribution(id: contributionId, status: status);
  }
}

class _FakeAttendanceDataSource extends AttendanceRemoteDataSource {
  _FakeAttendanceDataSource() : super(Dio(BaseOptions()));

  @override
  Future<List<AttendanceRecord>> getAttendances({String? eventId}) async {
    return [
      AttendanceRecord(
        id: _unsubmittedAttendanceId,
        userId: '11111111-1111-4111-8111-111111111111',
        eventId: '51111111-1111-4111-8111-111111111104',
        fotoSelfie: 'selfie.jpg',
        latitude: -6.1944,
        longitude: 106.8229,
        waktuAbsen: DateTime(2026, 12, 12, 8, 5),
        eventJudul: 'Kerja Bakti Hari Ini (Demo)',
        eventRewardsEligible: true,
      ),
    ];
  }
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required _FakeRewardDataSource dataSource,
  required Map<String, dynamic> user,
}) async {
  tester.view.physicalSize = const Size(900, 3600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: RewardsPage(
        user: user,
        dataSource: dataSource,
        attendanceDataSource: _FakeAttendanceDataSource(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
      'warga melihat poin, badge, riwayat, dan dapat mengajukan absensi layak',
      (
    tester,
  ) async {
    final dataSource = _FakeRewardDataSource();

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'user-1', 'role': 'WARGA', 'nama': 'Budi'},
    );

    expect(find.text('10 poin'), findsWidgets);
    expect(find.text('Relawan Aktif'), findsWidgets);
    expect(
      find.text('5 kegiatan layak terverifikasi • 10 poin'),
      findsOneWidget,
    );
    expect(
      find.text('10 kegiatan layak terverifikasi • 20 poin'),
      findsOneWidget,
    );
    expect(
      find.text('20 kegiatan layak terverifikasi • 40 poin'),
      findsOneWidget,
    );
    expect(find.text('5 dari 5 kegiatan • 10 poin'), findsOneWidget);
    expect(find.text('5 dari 10 kegiatan • 20 poin'), findsOneWidget);
    expect(find.text('5 dari 20 kegiatan • 40 poin'), findsOneWidget);
    final giftCatalog = find.byKey(const Key('gift-catalog-card'));
    expect(giftCatalog, findsOneWidget);
    expect(find.text('Hadiah untuk Warga'), findsOneWidget);
    expect(find.text('Jajanan Sehat'), findsOneWidget);
    expect(
      find.text('Contoh: susu, roti gandum, yoghurt, dan camilan sehat.'),
      findsOneWidget,
    );
    expect(find.text('Buah Segar'), findsOneWidget);
    expect(
      find.text('Contoh: apel, jeruk, pisang, dan buah musiman.'),
      findsOneWidget,
    );
    expect(find.text('Paket Makanan Sehat'), findsOneWidget);
    expect(
      find.text(
        'Paket berisi kombinasi makanan dan bahan pangan bergizi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Voucher Diskon Sembako'), findsOneWidget);
    expect(find.text('Voucher Mitra'), findsOneWidget);
    expect(find.text('Fase 2 • RT/RW'), findsNWidgets(3));
    expect(find.text('Fase 3 • Butuh Mitra'), findsNWidgets(2));
    for (final price in ['2 poin', '4 poin', '8 poin', '10 poin', '12 poin']) {
      expect(
        find.descendant(of: giftCatalog, matching: find.text(price)),
        findsOneWidget,
      );
    }
    expect(
      find.textContaining('Harga penukaran sudah ditetapkan'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Poin tidak dikurangi sebelum penukaran'),
      findsOneWidget,
    );
    expect(
      find.textContaining('belum ada mitra yang diklaim tersedia'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: giftCatalog,
        matching: find.byType(FilledButton),
      ),
      findsNothing,
    );
    expect(
      find.descendant(of: giftCatalog, matching: find.byType(TextButton)),
      findsNothing,
    );
    expect(
      find.descendant(
        of: giftCatalog,
        matching: find.byType(OutlinedButton),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: giftCatalog,
        matching: find.byType(ElevatedButton),
      ),
      findsNothing,
    );
    expect(find.text('Riwayat Kontribusi Saya'), findsOneWidget);
    expect(find.text('+2 poin'), findsOneWidget);
    expect(find.text('Ringkasan Komunitas'), findsNothing);
    expect(find.text('Absensi Layak yang Belum Diajukan'), findsOneWidget);

    await tester.ensureVisible(find.text('Ajukan'));
    await tester.tap(find.text('Ajukan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(dataSource.createdAttendanceIds, [_unsubmittedAttendanceId]);
    expect(dataSource.verifyCalls, isEmpty);
  });

  testWidgets('Ketua RT dapat menerima pengajuan dari antrean', (tester) async {
    final dataSource = _FakeRewardDataSource();

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'ketua-1', 'role': 'KETUA_RT', 'nama': 'Ketua'},
    );

    expect(find.text('Antrean Verifikasi Ketua RT'), findsOneWidget);
    expect(find.text('Ringkasan Komunitas'), findsOneWidget);
    expect(find.text('Budi Santoso (Demo)'), findsWidgets);

    await tester.tap(find.text('Terima'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Terima Kontribusi?'), findsOneWidget);

    await tester.tap(find.text('Terima').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(dataSource.verifyCalls, ['$_pendingId:VERIFIED:']);
  });

  testWidgets('Ketua RT menolak dengan alasan wajib', (tester) async {
    final dataSource = _FakeRewardDataSource();

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'ketua-1', 'role': 'KETUA_RT', 'nama': 'Ketua'},
    );

    await tester.tap(find.text('Tolak'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Tolak Kontribusi'), findsWidgets);

    await tester.tap(find.text('Tolak Kontribusi').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Alasan penolakan wajib diisi.'), findsOneWidget);
    expect(dataSource.verifyCalls, isEmpty);

    await tester.enterText(
      find.byType(TextField),
      'Bukti kerja fisik tidak cukup.',
    );
    await tester.tap(find.text('Tolak Kontribusi').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      dataSource.verifyCalls,
      ['$_pendingId:REJECTED:Bukti kerja fisik tidak cukup.'],
    );
  });

  testWidgets('Koordinator tidak melihat antrean verifikasi pada MVP', (
    tester,
  ) async {
    final dataSource = _FakeRewardDataSource();

    await _pumpPage(
      tester,
      dataSource: dataSource,
      user: const {'id': 'koord-1', 'role': 'KOORDINATOR', 'nama': 'Koord'},
    );

    expect(find.text('Antrean Verifikasi Ketua RT'), findsNothing);
    expect(find.text('Ringkasan Komunitas'), findsNothing);
    expect(find.text('Terima'), findsNothing);
    expect(find.text('Tolak'), findsNothing);
  });
}
