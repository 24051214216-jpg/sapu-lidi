import 'package:flutter/foundation.dart';

abstract final class ApiEndpoints {
  ApiEndpoints._();

  // Base URL backend SapuLidi.
  //
  // Urutan prioritas:
  // 1. --dart-define=API_BASE_URL=... (semua platform).
  // 2. Android (emulator): http://10.0.2.2:3000/api/v1 — alamat khusus
  //    emulator yang menunjuk ke localhost komputer pengembangan.
  // 3. Web, Windows, dan platform lain: http://localhost:3000/api/v1.
  static final String baseUrl = _resolveBaseUrl();

  static String _resolveBaseUrl() {
    const fromEnvironment = String.fromEnvironment('API_BASE_URL');

    if (fromEnvironment.isNotEmpty) {
      return fromEnvironment.replaceFirst(RegExp(r'/+$'), '');
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return 'http://localhost:3000/api/v1';
    }

    return 'http://10.0.2.2:3000/api/v1';
  }

  // Authentication endpoints.
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String requestOtp = '/auth/otp/request';
  static const String verifyOtp = '/auth/otp/verify';
  static const String resetPassword = '/auth/password/reset';
  static const String currentUser = '/auth/me';

  // Keuangan.
  static const String financeSummary = '/finance/summary';
  static const String financePayments = '/finance/payments';
  static const String financeContacts = '/finance/contacts';
  static const String financeCashReport = '/finance/cash-report.pdf';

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

  // Berita lingkungan.
  static const String news = '/news';
  static const String externalNews = '/news/external';

  // Notifikasi warga.
  static const String notifications = '/notifications';

  // Aspirasi warga.
  static const String aspirations = '/aspirations';

  // Community Rewards & Badges.
  static const String rewards = '/rewards';
  static const String myRewards = '/rewards/me';
  static const String publicRewards = '/rewards/public';
  static const String pendingRewards = '/rewards/pending';
  static const String rewardContributions = '/rewards/contributions';
  // Health check.
  static const String health = '/health';
}
