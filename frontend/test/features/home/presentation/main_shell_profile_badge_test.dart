import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sapu_lidi/features/home/presentation/pages/main_shell_page.dart';
import 'package:sapu_lidi/features/rewards/data/datasources/reward_remote_datasource.dart';
import 'package:sapu_lidi/features/rewards/data/models/reward_model.dart';

import '../../../helpers/fake_secure_storage.dart';

class _FakeRewardDataSource extends RewardRemoteDataSource {
  _FakeRewardDataSource(this.badges) : super(Dio(BaseOptions()));

  final List<RewardBadge> badges;

  @override
  Future<MyRewards> getMyRewards() async {
    return MyRewards(
      summary: RewardSummary(
        totalPoints: badges.isEmpty ? 0 : 10,
        verifiedCount: badges.isEmpty ? 0 : 5,
        pendingCount: 0,
        rejectedCount: 0,
        badges: badges,
      ),
      contributions: const [],
      ledger: const [],
    );
  }
}

Future<void> _openProfile(
  WidgetTester tester,
  _FakeRewardDataSource rewardDataSource, {
  bool bukaProfil = true,
}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: MainShellPage(
        storage: FakeSecureStorage(
          token: 'token-demo',
          user: demoUser,
        ),
        rewardDataSource: rewardDataSource,
      ),
    ),
  );

  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }

  if (!bukaProfil) return;

  await tester.ensureVisible(find.byType(CircleAvatar).first);
  await tester.tap(find.byType(CircleAvatar).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('border badge juga tampil pada avatar Beranda', (tester) async {
    await _openProfile(
      tester,
      _FakeRewardDataSource(const [
        RewardBadge(
          key: 'RELAWAN_AKTIF',
          label: 'Relawan Aktif',
          description: '5 kegiatan layak terverifikasi • 10 poin',
        ),
      ]),
      bukaProfil: false,
    );

    final frame = tester.widget<Container>(
      find.byKey(const Key('home-avatar-frame')),
    );
    final decoration = frame.decoration as BoxDecoration;

    expect(decoration.border?.top.color, const Color(0xFF107C41));
    expect(find.byKey(const Key('home-avatar-badge-medal')), findsOneWidget);
    expect(find.byKey(const Key('profile-primary-badge-chip')), findsNothing);
  });

  testWidgets('border Sahabat Lingkungan memakai gradasi eksklusif di Beranda',
      (
    tester,
  ) async {
    await _openProfile(
      tester,
      _FakeRewardDataSource(const [
        RewardBadge(
          key: 'SAHABAT_LINGKUNGAN',
          label: 'Sahabat Lingkungan',
          description: '10 kegiatan layak terverifikasi • 20 poin',
        ),
      ]),
      bukaProfil: false,
    );

    final frame = tester.widget<Container>(
      find.byKey(const Key('home-avatar-frame')),
    );
    final decoration = frame.decoration as BoxDecoration;

    expect(decoration.border, isNull);
    expect(decoration.gradient, isNotNull);
    expect(
      (decoration.gradient as LinearGradient).colors,
      [const Color(0xFF00C48C), const Color(0xFF006130)],
    );
    expect(find.byKey(const Key('home-avatar-badge-medal')), findsOneWidget);
  });

  testWidgets('border Sahabat Lingkungan memakai gradasi eksklusif di profil', (
    tester,
  ) async {
    await _openProfile(
      tester,
      _FakeRewardDataSource(const [
        RewardBadge(
          key: 'SAHABAT_LINGKUNGAN',
          label: 'Sahabat Lingkungan',
          description: '10 kegiatan layak terverifikasi • 20 poin',
        ),
      ]),
    );

    final frame = tester.widget<Container>(
      find.byKey(const Key('profile-avatar-frame')),
    );
    final decoration = frame.decoration as BoxDecoration;

    expect(decoration.border, isNull);
    expect(decoration.gradient, isNotNull);
    expect(
      (decoration.gradient as LinearGradient).colors,
      [const Color(0xFF00C48C), const Color(0xFF006130)],
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('profile-primary-badge-chip')),
        matching: find.text('Sahabat Lingkungan'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('border Pahlawan memakai gradasi emas paling eksklusif di profil',
      (
    tester,
  ) async {
    await _openProfile(
      tester,
      _FakeRewardDataSource(const [
        RewardBadge(
          key: 'PAHLAWAN_GOTONG_ROYONG',
          label: 'Pahlawan Gotong Royong',
          description: '20 kegiatan layak terverifikasi • 40 poin',
        ),
      ]),
    );

    final frame = tester.widget<Container>(
      find.byKey(const Key('profile-avatar-frame')),
    );
    final decoration = frame.decoration as BoxDecoration;

    expect(decoration.border, isNull);
    expect(
      (decoration.gradient as LinearGradient).colors,
      [const Color(0xFFFBBF24), const Color(0xFFB45309)],
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('profile-avatar-badge-medal')),
        matching: find.byIcon(Icons.military_tech_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('profile-primary-badge-chip')),
        matching: find.text('Pahlawan Gotong Royong'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('badge Relawan Aktif menjadi border avatar dan label profil', (
    tester,
  ) async {
    await _openProfile(
      tester,
      _FakeRewardDataSource(const [
        RewardBadge(
          key: 'RELAWAN_AKTIF',
          label: 'Relawan Aktif',
          description: '5 kegiatan layak terverifikasi • 10 poin',
        ),
      ]),
    );

    final frame = tester.widget<Container>(
      find.byKey(const Key('profile-avatar-frame')),
    );
    final decoration = frame.decoration as BoxDecoration;

    expect(decoration.border?.top.color, const Color(0xFF107C41));
    expect(
      find.byKey(const Key('profile-avatar-badge-medal')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('profile-primary-badge-chip')),
        matching: find.text('Relawan Aktif'),
      ),
      findsOneWidget,
    );
    expect(find.text('Badge yang diperoleh'), findsOneWidget);
    expect(
      find.text('5 kegiatan layak terverifikasi • 10 poin'),
      findsOneWidget,
    );
  });

  testWidgets('tanpa badge avatar profil tidak memiliki border badge', (
    tester,
  ) async {
    await _openProfile(tester, _FakeRewardDataSource(const []));

    final frame = tester.widget<Container>(
      find.byKey(const Key('profile-avatar-frame')),
    );

    expect(frame.decoration, isNull);
    expect(find.byKey(const Key('profile-avatar-badge-medal')), findsNothing);
    expect(find.byKey(const Key('profile-primary-badge-chip')), findsNothing);
  });
}
