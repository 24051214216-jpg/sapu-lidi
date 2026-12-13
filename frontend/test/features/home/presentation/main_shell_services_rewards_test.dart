import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sapu_lidi/features/rewards/presentation/pages/rewards_page.dart';
import 'package:sapu_lidi/main.dart';

import '../../../helpers/fake_secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('menu Layanan membuka Rewards & Badges', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      SapuLidiApp(
        storage: FakeSecureStorage(
          token: 'token-demo',
          user: demoUser,
        ),
      ),
    );

    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.ensureVisible(find.text('Layanan').first);
    await tester.tap(find.text('Layanan').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Rewards & Badges'), findsWidgets);

    await tester.tap(find.text('Rewards & Badges').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(RewardsPage), findsOneWidget);
  });
}
