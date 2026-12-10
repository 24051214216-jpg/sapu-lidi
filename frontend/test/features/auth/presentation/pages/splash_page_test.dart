import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sapu_lidi/main.dart';

import '../../../../helpers/fake_secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Tanpa sesi tersimpan, aplikasi membuka onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SapuLidiApp(storage: FakeSecureStorage()),
    );

    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Mulai Sekarang'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);
  });

  testWidgets('Dengan sesi tersimpan, aplikasi langsung membuka dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SapuLidiApp(
        storage: FakeSecureStorage(
          token: 'token-demo',
          user: demoUser,
        ),
      ),
    );

    // Beri waktu splash memeriksa sesi dan berpindah halaman.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Mulai Sekarang'), findsNothing);
    expect(find.textContaining('Warga Demo'), findsWidgets);
  });
}
