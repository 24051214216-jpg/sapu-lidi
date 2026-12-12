abstract final class ApiEndpoints {
  ApiEndpoints._();

  // Base URL backend SapuLidi.
  // Ubah saat build/run dengan:
  // flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000/api/v1
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000/api/v1',
  );

  // Authentication endpoints.
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String requestOtp = '/auth/otp/request';
  static const String verifyOtp = '/auth/otp/verify';
  static const String resetPassword = '/auth/password/reset';
  static const String currentUser = '/auth/me';

  // Keuangan.
  static const String financeSummary = '/finance/summary';

  // Buku tamu.
  static const String guests = '/guests';

  // E-Surat.
  static const String letters = '/letters';

  // Inventaris.
  static const String inventoryAssets = '/inventory/assets';
  static const String loans = '/loans';

  // Laporan SOS.
  static const String emergencies = '/emergencies';

  // Agenda kegiatan.
  static const String events = '/events';

  // Absensi kegiatan.
  static const String attendances = '/attendances';
  // Health check.
  static const String health = '/health';
}
