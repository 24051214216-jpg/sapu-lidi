import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../auth/data/datasources/auth_profile_remote_datasource.dart';
import '../../../finance/data/datasources/finance_remote_datasource.dart';
import '../../../finance/data/models/finance_summary_model.dart';
import '../../../onboarding/presentation/pages/onboarding_page.dart';
import '../../../finance/presentation/pages/finance_page.dart';
import '../../../inventory/presentation/pages/inventory_catalog_page.dart';
import '../../../e_letter/presentation/pages/letter_request_page.dart';
import '../../../guest_book/presentation/pages/guest_book_page.dart';
import '../../../aspiration/presentation/pages/aspirasi_page.dart';
import '../../../news/presentation/pages/berita_page.dart';
import '../../../emergency/presentation/pages/sos_page.dart';
import '../../../agenda/presentation/pages/agenda_list_page.dart';
import '../../../attendance/presentation/pages/attendance_history_page.dart';
import '../../../rewards/data/datasources/reward_remote_datasource.dart';
import '../../../rewards/data/models/reward_model.dart';
import '../../../rewards/presentation/pages/rewards_page.dart';
import 'home_page.dart';

class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key, this.storage, this.rewardDataSource});

  /// Dapat diisi implementasi lain saat pengujian atau saat sesi perlu
  /// dibagikan dari halaman sebelumnya.
  final SecureStorage? storage;

  /// Dapat diisi saat pengujian agar ringkasan Rewards tidak memanggil jaringan.
  final RewardRemoteDataSource? rewardDataSource;

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  static const Color _green = Color(0xFF107C41);
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);

  late final SecureStorage _storage = widget.storage ?? SecureStorage();

  int _selectedIndex = 0;
  Map<String, dynamic> _user = <String, dynamic>{};
  FinanceSummary? _financeSummary;
  RewardSummary? _rewardSummary;
  bool _isLoading = true;
  bool _isLoadingRewards = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  // ============================================================
  // MEMUAT PROFIL PENGGUNA
  // ============================================================

  Future<void> _loadUser() async {
    try {
      // 1. Membaca profil yang tersimpan secara lokal.
      final cachedUser = await _storage.getUser();

      if (!mounted) return;

      // Data lokal tetap dapat digunakan jika server bermasalah.
      setState(() {
        _user = cachedUser;
      });

      // 2. Memastikan access token tersedia.
      final token = await _storage.getAccessToken();

      if (token == null || token.isEmpty) {
        await _redirectToOnboarding();
        return;
      }

      // 3. Mengambil profil terbaru dari backend.
      final profileDataSource = AuthProfileRemoteDataSource(
        DioClient.create(storage: _storage),
      );

      // Ringkasan keuangan dan Rewards dimuat terpisah agar kegagalannya
      // tidak menghalangi tampilnya profil warga.
      _loadFinanceSummary();
      _loadRewardsSummary();

      final latestUser = await profileDataSource.getCurrentUser();

      // 4. Memperbarui data profil lokal.
      await _storage.saveUser(latestUser);

      if (!mounted) return;

      setState(() {
        _user = latestUser;
      });
    } on DioException catch (error) {
      debugPrint(
        'Gagal mengambil profil dari server: ${error.message}',
      );

      // Token tidak valid atau sudah kedaluwarsa.
      if (error.response?.statusCode == 401) {
        await _redirectToOnboarding();
        return;
      }

      // Jika server tidak dapat dijangkau, data lokal tetap digunakan.
    } catch (error) {
      debugPrint('Gagal memuat profil pengguna: $error');

      // Data lokal tidak dihapus jika terjadi kegagalan sementara.
    } finally {
      if (mounted && _isLoading) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // RINGKASAN KEUANGAN UNTUK DASHBOARD
  // ============================================================

  Future<void> _loadFinanceSummary() async {
    try {
      final summary = await FinanceRemoteDataSource(
        DioClient.create(storage: _storage),
      ).getSummary();

      if (!mounted) return;

      setState(() {
        _financeSummary = summary;
      });
    } catch (_) {
      // Kartu keuangan tetap menampilkan status belum tersedia tanpa
      // mengganggu bagian dashboard lainnya.
    }
  }

  Future<void> _loadRewardsSummary() async {
    try {
      final rewards = await (widget.rewardDataSource ??
              RewardRemoteDataSource(DioClient.create(storage: _storage)))
          .getMyRewards();

      if (!mounted) return;

      setState(() {
        _rewardSummary = rewards.summary;
      });
    } catch (_) {
      // Kartu Rewards pada profil tetap dapat dibuka untuk memuat ulang dan
      // menampilkan pesan error yang sesuai di halaman Rewards.
    } finally {
      if (mounted && _isLoadingRewards) {
        setState(() {
          _isLoadingRewards = false;
        });
      }
    }
  }

  void _openRewards() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => RewardsPage(user: _user)),
    );
  }

  /// Badge utama untuk aksen avatar profil: tier jumlah tertinggi didahulukan.
  RewardBadge? get _primaryBadge {
    final badges = _rewardSummary?.badges ?? const <RewardBadge>[];
    if (badges.isEmpty) return null;

    const priority = [
      'PAHLAWAN_GOTONG_ROYONG',
      'SAHABAT_LINGKUNGAN',
      'RELAWAN_AKTIF',
      'WARGA_KONSISTEN',
    ];

    for (final key in priority) {
      for (final badge in badges) {
        if (badge.key == key) return badge;
      }
    }

    return badges.first;
  }

  Color get _primaryBadgeColor {
    return switch (_primaryBadge?.key) {
      'PAHLAWAN_GOTONG_ROYONG' => const Color(0xFFD97706),
      'SAHABAT_LINGKUNGAN' => const Color(0xFF0E9F6E),
      'WARGA_KONSISTEN' => const Color(0xFF7C3AED),
      _ => _green,
    };
  }

  LinearGradient? get _primaryBadgeGradient {
    return switch (_primaryBadge?.key) {
      'PAHLAWAN_GOTONG_ROYONG' => const LinearGradient(
          colors: [Color(0xFFFBBF24), Color(0xFFB45309)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      'SAHABAT_LINGKUNGAN' => const LinearGradient(
          colors: [Color(0xFF00C48C), Color(0xFF006130)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      _ => null,
    };
  }

  double get _primaryBadgeFramePadding {
    return switch (_primaryBadge?.key) {
      'PAHLAWAN_GOTONG_ROYONG' => 7,
      'SAHABAT_LINGKUNGAN' => 5,
      _ => 4,
    };
  }

  IconData get _primaryBadgeIcon {
    return _primaryBadge?.key == 'PAHLAWAN_GOTONG_ROYONG'
        ? Icons.military_tech_rounded
        : Icons.emoji_events_rounded;
  }

  Color _badgeColorForKey(String key) {
    return switch (key) {
      'PAHLAWAN_GOTONG_ROYONG' => const Color(0xFFD97706),
      'SAHABAT_LINGKUNGAN' => const Color(0xFF0E9F6E),
      'WARGA_KONSISTEN' => const Color(0xFF7C3AED),
      _ => _green,
    };
  }

  String _formatBadgeDate(DateTime? date) {
    if (date == null) return '-';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // ============================================================
  // UBAH NAMA PROFIL
  // ============================================================

  Future<void> _editName() async {
    String? savedNama;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => EditNameDialog(
        initialName: _user['nama']?.toString() ?? '',
        errorMessageBuilder: _profileErrorMessage,
        onSave: (nama) async {
          final updated = await AuthProfileRemoteDataSource(
            DioClient.create(storage: _storage),
          ).updateName(nama);

          await _storage.saveUser(updated);
          savedNama = nama;
        },
      ),
    );

    if (saved == true && mounted && savedNama != null) {
      setState(() {
        _user = {..._user, 'nama': savedNama};
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nama profil berhasil diperbarui.',
            style: GoogleFonts.inter(fontSize: 12),
          ),
          backgroundColor: _greenDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _profileErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      final serverMessage = data is Map ? data['message']?.toString() : null;

      if (error.response?.statusCode == 401) {
        return 'Sesi kamu sudah berakhir. Silakan login kembali.';
      }

      if (serverMessage != null && serverMessage.isNotEmpty) {
        return serverMessage;
      }
    }

    final message = error.toString().replaceFirst('Exception: ', '').trim();
    if (message.isNotEmpty && message != 'Exception') return message;

    return 'Nama belum dapat diperbarui. Silakan coba lagi.';
  }

  // ============================================================
  // KEMBALI KE ONBOARDING
  // ============================================================

  Future<void> _redirectToOnboarding() async {
    await _storage.deleteSession();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const OnboardingPage(),
      ),
      (route) => false,
    );
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Keluar dari akun?',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Kamu perlu login kembali untuk mengakses layanan warga.',
            style: GoogleFonts.inter(
              fontSize: 13,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _green,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    await _storage.deleteSession();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const OnboardingPage(),
      ),
      (route) => false,
    );
  }

  // ============================================================
  // NAVIGASI UTAMA
  // ============================================================

  void _navigateTo(int index) {
    if (index < 0 || index > 4) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  // ============================================================
  // NAVIGASI LAYANAN
  // ============================================================

  void _openESurat() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LetterRequestPage(user: _user),
      ),
    );
  }

  void _openGuestBook() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GuestBookPage(user: _user),
      ),
    );
  }

  void _openAspirasi() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AspirasiPage(
          user: _user,
          onOpenProfile: () {
            Navigator.of(context).pop();
            _navigateTo(4);
          },
        ),
      ),
    );
  }

  void _openBerita({String? newsId}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BeritaPage(
          user: _user,
          initialNewsId: newsId,
          onOpenProfile: () {
            Navigator.of(context).pop();
            _navigateTo(4);
          },
        ),
      ),
    );
  }

  void _openInventory() {
    _navigateTo(2);
  }

  // ============================================================
  // NAVIGASI SOS
  // ============================================================

  void _openSosPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SosPage(user: _user),
      ),
    );
  }

  void _openAgenda() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AgendaListPage(user: _user),
      ),
    );
  }

  void _openAttendanceHistory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AttendanceHistoryPage(user: _user),
      ),
    );
  }

  // ============================================================
  // JUDUL HALAMAN
  // ============================================================

  String get _pageTitle {
    switch (_selectedIndex) {
      case 0:
        return 'Beranda Warga';
      case 1:
        return 'Keuangan Warga';
      case 2:
        return 'Inventaris Warga';
      case 3:
        return 'Layanan Warga';
      case 4:
        return 'Profil Warga';
      default:
        return 'SapuLidi';
    }
  }

  // ============================================================
  // HALAMAN UTAMA
  // ============================================================

  Widget _buildCurrentPage() {
    switch (_selectedIndex) {
      case 0:
        return HomePage(
          user: _user,
          financeSummary: _financeSummary,
          rewardSummary: _rewardSummary,
          onNavigate: _navigateTo,
          onSos: _openSosPage,
          onOpenBerita: _openBerita,
          onOpenNewsDetail: (id) => _openBerita(newsId: id),
        );

      case 1:
        return FinancePage(user: _user);

      case 2:
        return InventoryCatalogPage(user: _user);

      case 3:
        return _ServicesPage(
          onOpenESurat: _openESurat,
          onOpenGuestBook: _openGuestBook,
          onOpenAspirasi: _openAspirasi,
          onOpenInventory: _openInventory,
          onOpenAgenda: _openAgenda,
          onOpenAttendanceHistory: _openAttendanceHistory,
          onOpenRewards: _openRewards,
        );

      case 4:
        return _buildProfile();

      default:
        return HomePage(
          user: _user,
          financeSummary: _financeSummary,
          rewardSummary: _rewardSummary,
          onNavigate: _navigateTo,
          onSos: _openSosPage,
          onOpenBerita: _openBerita,
          onOpenNewsDetail: (id) => _openBerita(newsId: id),
        );
    }
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildPageHeader() {
    if (_selectedIndex == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(17, 12, 17, 12),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: const Color(0xFFE8FFF0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.home_work_rounded,
              color: _green,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              _pageTitle,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _greenDark,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(
              Icons.logout_rounded,
              color: _green,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PROFIL
  // ============================================================

  Widget _buildProfile() {
    final namaValue = _user['nama']?.toString().trim() ?? '';

    final nama = namaValue.isNotEmpty ? namaValue : 'Warga SapuLidi';

    final noHp = _user['noHp']?.toString() ?? '-';
    final email = _user['email']?.toString() ?? '-';
    final blok = _user['blokRumah']?.toString() ?? '-';
    final rumah = _user['noRumah']?.toString() ?? '-';
    final status = _user['status']?.toString() ?? '-';
    final role = _user['role']?.toString() ?? '-';

    final emailVerified = _user['emailVerified'] == true;

    final initial = nama.isEmpty ? 'W' : nama[0].toUpperCase();

    return Container(
      color: _background,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(17, 25, 17, 30),
        children: [
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  key: const Key('profile-avatar-frame'),
                  padding: _primaryBadge == null
                      ? EdgeInsets.zero
                      : EdgeInsets.all(_primaryBadgeFramePadding),
                  decoration: _primaryBadge == null
                      ? null
                      : _primaryBadgeGradient != null
                          ? BoxDecoration(
                              gradient: _primaryBadgeGradient,
                              borderRadius: BorderRadius.circular(31),
                              boxShadow: [
                                BoxShadow(
                                  color: _primaryBadgeColor.withValues(
                                      alpha: 0.28),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            )
                          : BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(31),
                              border: Border.all(
                                color: _primaryBadgeColor,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _primaryBadgeColor.withValues(
                                      alpha: 0.22),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                  child: Container(
                    padding: _primaryBadgeGradient == null
                        ? EdgeInsets.zero
                        : const EdgeInsets.all(2),
                    decoration: _primaryBadgeGradient == null
                        ? null
                        : BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(29),
                          ),
                    child: Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8FFF0),
                        borderRadius: BorderRadius.circular(27),
                      ),
                      child: Center(
                        child: Text(
                          initial,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: _green,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_primaryBadge != null)
                  Positioned(
                    right: -6,
                    bottom: -6,
                    child: Container(
                      key: const Key('profile-avatar-badge-medal'),
                      width: _primaryBadge?.key == 'PAHLAWAN_GOTONG_ROYONG'
                          ? 34
                          : 28,
                      height: _primaryBadge?.key == 'PAHLAWAN_GOTONG_ROYONG'
                          ? 34
                          : 28,
                      decoration: BoxDecoration(
                        color: _primaryBadgeColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: _primaryBadgeColor.withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        _primaryBadgeIcon,
                        size: _primaryBadge?.key == 'PAHLAWAN_GOTONG_ROYONG'
                            ? 18
                            : 15,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Text(
            nama,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          if (_primaryBadge != null) ...[
            const SizedBox(height: 8),
            Center(
              child: Container(
                key: const Key('profile-primary-badge-chip'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _primaryBadgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _primaryBadgeColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _primaryBadgeIcon,
                      size: 13,
                      color: _primaryBadgeColor,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _primaryBadge!.label,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: _primaryBadgeColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 5),
          Text(
            'Profil Warga SapuLidi',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _muted,
            ),
          ),
          const SizedBox(height: 25),
          _profileItem(
            Icons.phone_android_rounded,
            'Nomor WhatsApp',
            noHp,
          ),
          _profileItem(
            Icons.email_outlined,
            'Email',
            email,
          ),
          _profileItem(
            Icons.location_on_outlined,
            'Blok Rumah',
            blok,
          ),
          _profileItem(
            Icons.home_outlined,
            'Nomor Rumah',
            rumah,
          ),
          _profileItem(
            Icons.verified_user_outlined,
            'Status Akun',
            status,
          ),
          _profileItem(
            Icons.badge_outlined,
            'Role',
            role,
          ),
          _profileItem(
            Icons.mark_email_read_outlined,
            'Verifikasi Email',
            emailVerified ? 'Terverifikasi' : 'Belum terverifikasi',
          ),
          const SizedBox(height: 22),
          _rewardsProfileCard(),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _editName,
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Ubah Nama'),
            style: FilledButton.styleFrom(
              backgroundColor: _green,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar dari Akun'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(
                color: Color(0xFFE9B7B7),
              ),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rewardsProfileCard() {
    final summary = _rewardSummary;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFDFEEE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.emoji_events_outlined,
                size: 20,
                color: _green,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rewards & Badges',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isLoadingRewards
                          ? 'Memuat poin...'
                          : summary == null
                              ? 'Poin belum dapat dimuat'
                              : '${summary.totalPoints} poin • ${summary.verifiedCount} kegiatan terverifikasi',
                      style: GoogleFonts.inter(fontSize: 11, color: _muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (summary != null && summary.badges.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Badge yang diperoleh',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: _text,
              ),
            ),
            const SizedBox(height: 8),
            for (final badge in summary.badges)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: _badgeColorForKey(badge.key)
                            .withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _badgeColorForKey(badge.key)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        badge.key == 'PAHLAWAN_GOTONG_ROYONG'
                            ? Icons.military_tech_rounded
                            : Icons.emoji_events_rounded,
                        size: 16,
                        color: _badgeColorForKey(badge.key),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            badge.label,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: _text,
                            ),
                          ),
                          Text(
                            [
                              if (badge.description != null &&
                                  badge.description!.isNotEmpty)
                                badge.description!,
                              if (badge.awardedAt != null)
                                'Diraih ${_formatBadgeDate(badge.awardedAt)}',
                            ].join(' • '),
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: _muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _openRewards,
              icon: const Icon(Icons.chevron_right_rounded, size: 16),
              label: const Text('Lihat Riwayat'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileItem(
    IconData icon,
    String label,
    String value,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFDFEEE4),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 19,
            color: _green,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: _muted,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BOTTOM NAVIGATION ITEM
  // ============================================================

  Widget _buildNavItem({
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required int index,
  }) {
    final selected = _selectedIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => _navigateTo(index),
        child: SizedBox(
          height: 65,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? selectedIcon : icon,
                size: 22,
                color: selected ? _green : _muted,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? _green : _muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // Urutan: Beranda - Keuangan - SOS - Inventaris - Layanan
  // ============================================================

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 67,
          child: Row(
            children: [
              _buildNavItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: 'Beranda',
                index: 0,
              ),
              _buildNavItem(
                icon: Icons.account_balance_wallet_outlined,
                selectedIcon: Icons.account_balance_wallet_rounded,
                label: 'Keuangan',
                index: 1,
              ),

              // Tombol SOS
              Expanded(
                child: InkWell(
                  onTap: _openSosPage,
                  child: SizedBox(
                    height: 67,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFFC62828),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFC62828)
                                    .withValues(alpha: 0.22),
                                blurRadius: 9,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.sos_rounded,
                            color: Colors.white,
                            size: 27,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              _buildNavItem(
                icon: Icons.inventory_2_outlined,
                selectedIcon: Icons.inventory_2_rounded,
                label: 'Inventaris',
                index: 2,
              ),
              _buildNavItem(
                icon: Icons.grid_view_rounded,
                selectedIcon: Icons.grid_view_rounded,
                label: 'Layanan',
                index: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: _background,
        body: Center(
          child: CircularProgressIndicator(
            color: _green,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildPageHeader(),
            Expanded(
              child: _buildCurrentPage(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }
}

typedef EditNameSaver = Future<void> Function(String nama);
typedef EditNameErrorBuilder = String Function(Object error);

/// Dialog ubah nama profil.
///
/// Controller dimiliki oleh State dialog dan hanya di-dispose pada
/// [State.dispose], yaitu setelah route dialog benar-benar unmount. Pola ini
/// menghindari controller yang masih dipakai `TextField` saat animasi tutup
/// dialog masih berjalan.
class EditNameDialog extends StatefulWidget {
  const EditNameDialog({
    super.key,
    required this.initialName,
    required this.onSave,
    this.errorMessageBuilder,
  });

  final String initialName;
  final EditNameSaver onSave;
  final EditNameErrorBuilder? errorMessageBuilder;

  @override
  State<EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<EditNameDialog> {
  static const Color _green = Color(0xFF107C41);
  static const Color _muted = Color(0xFF718078);

  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  bool _saving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;

    final nama = _controller.text.trim();

    if (nama.length < 3) {
      setState(() => _errorMessage = 'Nama minimal 3 karakter.');
      return;
    }

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(nama);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _errorMessage = widget.errorMessageBuilder?.call(error) ??
            'Nama belum dapat diperbarui. Periksa koneksi lalu coba lagi.';
      });
      return;
    }

    if (!mounted) return;

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Ubah Nama',
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w800,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nama yang tampil di profil dan aktivitasmu. '
            'Nomor HP, blok/nomor rumah, dan status akun tidak '
            'dapat diubah di sini.',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama lengkap',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: Colors.red.shade700,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _green),
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}

// ============================================================
// HALAMAN LAYANAN
// ============================================================

class _ServicesPage extends StatelessWidget {
  const _ServicesPage({
    required this.onOpenESurat,
    required this.onOpenGuestBook,
    required this.onOpenAspirasi,
    required this.onOpenInventory,
    required this.onOpenAgenda,
    required this.onOpenAttendanceHistory,
    required this.onOpenRewards,
  });

  final VoidCallback onOpenESurat;
  final VoidCallback onOpenGuestBook;
  final VoidCallback onOpenAspirasi;
  final VoidCallback onOpenInventory;
  final VoidCallback onOpenAgenda;
  final VoidCallback onOpenAttendanceHistory;
  final VoidCallback onOpenRewards;

  static const Color _green = Color(0xFF107C41);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);

  @override
  Widget build(BuildContext context) {
    final services = [
      (
        icon: Icons.description_outlined,
        title: 'E-Surat',
        description: 'Pengajuan surat administrasi warga.',
        onTap: onOpenESurat,
      ),
      (
        icon: Icons.handyman_outlined,
        title: 'Pinjam Alat',
        description: 'Informasi peminjaman barang bersama.',
        onTap: onOpenInventory,
      ),
      (
        icon: Icons.person_search_outlined,
        title: 'Lapor Tamu',
        description: 'Pelaporan informasi tamu lingkungan.',
        onTap: onOpenGuestBook,
      ),
      (
        icon: Icons.event_rounded,
        title: 'Agenda Kegiatan',
        description: 'Jadwal kegiatan RT/RW dan kehadiran.',
        onTap: onOpenAgenda,
      ),
      (
        icon: Icons.fact_check_outlined,
        title: 'Riwayat Absensi',
        description: 'Catatan kehadiran kegiatan warga.',
        onTap: onOpenAttendanceHistory,
      ),
      (
        icon: Icons.emoji_events_outlined,
        title: 'Rewards & Badges',
        description: 'Poin kontribusi gotong royong dan badge warga.',
        onTap: onOpenRewards,
      ),
      (
        icon: Icons.forum_outlined,
        title: 'Aspirasi',
        description: 'Sampaikan saran dan masukan warga.',
        onTap: onOpenAspirasi,
      ),
    ];

    return Container(
      color: const Color(0xFFF4FBF6),
      child: ListView(
        padding: const EdgeInsets.all(17),
        children: [
          Text(
            'Semua layanan warga dalam satu tempat.',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _muted,
            ),
          ),
          const SizedBox(height: 17),
          for (final service in services)
            Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: service.onTap,
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFDFEEE4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8FFF0),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            service.icon,
                            color: _green,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.title,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: _text,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                service.description,
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  color: _muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: _muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 5),
          Text(
            'Informasi',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _muted,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Pilih layanan yang ingin kamu gunakan.',
            style: GoogleFonts.inter(
              fontSize: 10,
              height: 1.5,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }
}
