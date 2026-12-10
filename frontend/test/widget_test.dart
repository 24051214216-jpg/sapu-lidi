import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sapu_lidi/main.dart';

import 'helpers/fake_secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Aplikasi SapuLidi menampilkan halaman onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SapuLidiApp(storage: FakeSecureStorage()),
    );

    // SplashPage memeriksa sesi tersimpan, lalu berpindah ke onboarding.
    // Gunakan pump terbatas karena indikator loading beranimasi terus-menerus.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Mulai Sekarang'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);
  });
}
