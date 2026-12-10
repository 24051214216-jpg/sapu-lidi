import 'package:flutter/material.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../home/presentation/pages/main_shell_page.dart';
import '../../../onboarding/presentation/pages/onboarding_page.dart';
import '../../data/datasources/auth_profile_remote_datasource.dart';

/// Menentukan tujuan awal aplikasi berdasarkan sesi yang tersimpan.
///
/// Token dan profil disimpan di Secure Storage. Jika profil lokal masih ada,
/// dashboard dapat dibuka tanpa menunggu jaringan; MainShellPage akan memuat
/// profil terbaru dan menangani token yang sudah kedaluwarsa.
class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    this.storage,
    this.sessionTimeout = const Duration(seconds: 10),
  });

  /// Dapat diisi implementasi lain saat pengujian.
  final SecureStorage? storage;

  /// Batas waktu pemeriksaan sesi agar aplikasi tidak tertahan di splash
  /// ketika penyimpanan perangkat tidak merespons.
  final Duration sessionTimeout;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  late final SecureStorage _storage = widget.storage ?? SecureStorage();

  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      await _resolveSession().timeout(widget.sessionTimeout);
    } catch (_) {
      // Token tidak valid, storage belum siap, server tidak terjangkau, atau
      // pemeriksaan melewati batas waktu. Jangan menahan pengguna di splash;
      // arahkan ke onboarding agar dapat login ulang.
      await _clearSessionSafely();

      if (!mounted) return;

      _goToOnboarding();
    }
  }

  Future<void> _clearSessionSafely() async {
    try {
      await _storage.deleteSession().timeout(const Duration(seconds: 2));
    } catch (_) {
      // Abaikan kegagalan pembersihan storage pada kondisi darurat.
    }
  }

  Future<void> _resolveSession() async {
    final token = await _storage.getAccessToken();

    if (!mounted) return;

    if (token == null || token.isEmpty) {
      _goToOnboarding();
      return;
    }

    final cachedUser = await _storage.getUser();

    if (!mounted) return;

    if (cachedUser.isNotEmpty) {
      _goToMainShell();
      return;
    }

    final user = await AuthProfileRemoteDataSource(
      DioClient.create(storage: _storage),
    ).getCurrentUser();

    await _storage.saveUser(user);

    if (!mounted) return;

    _goToMainShell();
  }

  void _goToOnboarding() {
    if (_navigated || !mounted) return;
    _navigated = true;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const OnboardingPage(),
      ),
    );
  }

  void _goToMainShell() {
    if (_navigated || !mounted) return;
    _navigated = true;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MainShellPage(storage: _storage),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.22),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: const Icon(
                Icons.handshake_rounded,
                color: AppColors.onPrimary,
                size: 46,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'SapuLidi',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'SuperApp Layanan Warga RT/RW',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
