import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../../agenda/presentation/pages/agenda_list_page.dart';
import '../../../aspiration/presentation/pages/aspirasi_page.dart';
import '../../../e_letter/presentation/pages/letter_request_page.dart';
import '../../../finance/data/models/finance_summary_model.dart';
import '../../../guest_book/presentation/pages/guest_book_page.dart';
import '../../../news/data/datasources/news_remote_datasource.dart';
import '../../../news/data/repositories/news_repository_impl.dart';
import '../../../news/domain/entities/news_article.dart';
import '../../../news/domain/repositories/news_repository.dart';
import '../../../news/domain/usecases/get_news.dart';
import '../../../notification/domain/repositories/notification_repository.dart';
import '../../../notification/domain/usecases/get_notifications.dart';
import '../../../notification/presentation/pages/notification_list_page.dart';
import '../../../notification/data/datasources/notification_remote_datasource.dart';
import '../../../notification/data/repositories/notification_repository_impl.dart';
import '../../../rewards/data/models/reward_model.dart';
import 'panduan_warga_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.user,
    required this.onNavigate,
    required this.onSos,
    required this.onOpenBerita, // ✅ Tambahan parameter
    this.financeSummary,
    this.rewardSummary,
    this.newsRepository,
    this.onOpenNewsDetail,
    this.notificationRepository,
  });

  final Map<String, dynamic> user;
  final FinanceSummary? financeSummary;
  final RewardSummary? rewardSummary;
  final ValueChanged<int> onNavigate;
  final VoidCallback onSos;
  final VoidCallback onOpenBerita; // ✅ Tambahan properti

  /// Dapat diisi saat pengujian untuk pratinjau warta terkini.
  final NewsRepository? newsRepository;

  /// Dipanggil saat kartu warta diketuk dengan id berita terkait.
  final ValueChanged<String>? onOpenNewsDetail;

  /// Dapat diisi saat pengujian untuk lonceng notifikasi Beranda.
  final NotificationRepository? notificationRepository;

  static const Color _green = Color(0xFF107C41);
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _mint = Color(0xFFE8FFF0);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _border = Color(0xFFBDEFD2);

  String get _name {
    final value = user['nama']?.toString().trim();
    return value == null || value.isEmpty ? 'Warga SapuLidi' : value;
  }

  String get _initial => _name.isEmpty ? 'W' : _name[0].toUpperCase();

  RewardBadge? get _primaryBadge {
    final badges = rewardSummary?.badges ?? const <RewardBadge>[];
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

  IconData get _primaryBadgeIcon {
    return _primaryBadge?.key == 'PAHLAWAN_GOTONG_ROYONG'
        ? Icons.military_tech_rounded
        : Icons.emoji_events_rounded;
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

  String get _address {
    final block = user['blokRumah']?.toString().trim() ?? '';
    final number = user['noRumah']?.toString().trim() ?? '';

    final parts = <String>[
      if (block.isNotEmpty && block != '-') 'Blok $block',
      if (number.isNotEmpty && number != '-') 'No. $number',
    ];

    return parts.isEmpty ? 'Alamat belum tersedia' : parts.join(' • ');
  }

  String get _status {
    final value = user['status']?.toString().trim();
    return value == null || value.isEmpty ? 'Status belum tersedia' : value;
  }

  String _formatRupiah(num value) {
    final digits = value.round().abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    final sign = value < 0 ? '-' : '';
    return '${sign}Rp $buffer';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 23),
                _buildGreeting(),
                const SizedBox(height: 20),
                _buildGotongRoyongBanner(context),
                const SizedBox(height: 14),
                _buildSosCard(),
                const SizedBox(height: 25),
                _buildFinanceCard(context),
                const SizedBox(height: 25),
                _buildAgendaCard(context),
                const SizedBox(height: 25),
                _buildSectionTitle(
                  'Layanan Warga',
                  'Akses layanan lingkungan dengan mudah',
                  trailing: 'Lihat semua',
                  onTrailingTap: () => onNavigate(3),
                ),
                const SizedBox(height: 14),
                _buildServices(context),
                const SizedBox(height: 25),
                _buildSectionTitle(
                  'Warta Terkini',
                  'Informasi terbaru lingkungan',
                  trailing: 'Lihat semua',
                  onTrailingTap: onOpenBerita, // ✅ Diubah ke onOpenBerita
                ),
                const SizedBox(height: 14),
                _buildNewsPreview(), // ✅ Diubah ke _buildNewsPreview
                const SizedBox(height: 23),
                _buildCommunitySlogan(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _green,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.home_work_rounded,
            color: Colors.white,
            size: 23,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SAPULIDI',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: _greenDark,
                ),
              ),
              Text(
                'Beranda Warga',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
        _NotificationBell(repository: notificationRepository),
        const SizedBox(width: 5),
        InkWell(
          onTap: () => onNavigate(4),
          borderRadius: BorderRadius.circular(30),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                key: const Key('home-avatar-frame'),
                padding: _primaryBadge == null
                    ? EdgeInsets.zero
                    : EdgeInsets.all(
                        _primaryBadgeGradient == null
                            ? 2
                            : _primaryBadge?.key == 'PAHLAWAN_GOTONG_ROYONG'
                                ? 4
                                : 3,
                      ),
                decoration: _primaryBadge == null
                    ? null
                    : _primaryBadgeGradient != null
                        ? BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: _primaryBadgeGradient,
                            boxShadow: [
                              BoxShadow(
                                color:
                                    _primaryBadgeColor.withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          )
                        : BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _primaryBadgeColor,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    _primaryBadgeColor.withValues(alpha: 0.2),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                child: Container(
                  padding: _primaryBadgeGradient == null
                      ? EdgeInsets.zero
                      : const EdgeInsets.all(2),
                  decoration: _primaryBadgeGradient == null
                      ? null
                      : const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: _mint,
                    child: Text(
                      _initial,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        color: _greenDark,
                      ),
                    ),
                  ),
                ),
              ),
              if (_primaryBadge != null)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    key: const Key('home-avatar-badge-medal'),
                    width: _primaryBadge?.key == 'PAHLAWAN_GOTONG_ROYONG'
                        ? 20
                        : 16,
                    height: _primaryBadge?.key == 'PAHLAWAN_GOTONG_ROYONG'
                        ? 20
                        : 16,
                    decoration: BoxDecoration(
                      color: _primaryBadgeColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: _primaryBadgeColor.withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      _primaryBadgeIcon,
                      size: _primaryBadge?.key == 'PAHLAWAN_GOTONG_ROYONG'
                          ? 12
                          : 10,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selamat datang,',
          style: GoogleFonts.inter(
            fontSize: 12,
            color: _muted,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                _name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: _text,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: _green,
                    size: 13,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _status.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      color: _greenDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 15,
              color: _green,
            ),
            const SizedBox(width: 4),
            Text(
              _address,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: _muted,
              ),
            ),
            const SizedBox(width: 5),
            const Icon(
              Icons.verified_rounded,
              color: _green,
              size: 13,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGotongRoyongBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_greenDark, _green, Color(0xFF36A765)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(21),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -5,
            bottom: -15,
            child: Icon(
              Icons.volunteer_activism_rounded,
              size: 112,
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'SAPULIDI COMMUNITY',
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Bersama Membangun\nLingkungan yang Peduli',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 17,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Rukun warganya, nyaman lingkungannya.',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PanduanWargaPage(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Panduan Warga',
                              style: GoogleFonts.inter(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: _greenDark,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: _greenDark,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.cleaning_services_rounded,
                color: Color(0xFF96F7AF),
                size: 65,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSosCard() {
    return Material(
      color: const Color(0xFFFFF1EF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onSos,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFFD7D1)),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFDEDA),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.sos_rounded,
                  color: Color(0xFFC62828),
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BUTUH BANTUAN DARURAT?',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                        color: const Color(0xFFB3261E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Akses bantuan darurat lingkungan',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: const Color(0xFF805C58),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFC62828),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'SOS',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinanceCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: _green,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kas & Iuran Warga',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => onNavigate(1),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: _green,
                ),
                child: Text(
                  'Lihat',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FAF3),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.savings_outlined,
                  color: _green,
                  size: 25,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saldo Kas Lingkungan',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: _muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        financeSummary == null
                            ? 'Belum tersedia'
                            : _formatRupiah(financeSummary!.kas.saldo),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _greenDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.lock_outline_rounded,
                  color: _green,
                  size: 17,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: 19,
                color: _green,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Status Iuran Warga',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _text,
                  ),
                ),
              ),
              Text(
                financeSummary?.tagihanAktif == null
                    ? 'Semua lunas'
                    : '${financeSummary!.tagihanAktif!.periode} • '
                        '${financeSummary!.tagihanAktif!.statusLabel}',
                style: GoogleFonts.inter(
                  fontSize: 9,
                  color: _muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => onNavigate(1),
              style: OutlinedButton.styleFrom(
                foregroundColor: _green,
                side: const BorderSide(color: _border),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: Text(
                'Buka Ringkasan Keuangan',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgendaCard(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(
          'Agenda Wajib Warga',
          'Kegiatan dan jadwal lingkungan',
        ),
        const SizedBox(height: 13),
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AgendaListPage(user: user),
              ),
            );
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.event_available_outlined,
                  color: _green,
                  size: 31,
                ),
                const SizedBox(height: 9),
                Text(
                  'Jadwal Kegiatan RT/RW',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Lihat kegiatan yang akan datang, sedang '
                  'berlangsung, dan telah selesai.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    height: 1.5,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Lihat Agenda',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _green,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: _green,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(
    String title,
    String subtitle, {
    String? trailing,
    VoidCallback? onTrailingTap,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          TextButton(
            onPressed: onTrailingTap,
            style: TextButton.styleFrom(
              foregroundColor: _green,
              padding: const EdgeInsets.symmetric(horizontal: 3),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              trailing,
              style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildServices(BuildContext context) {
    final services = [
      _ServiceItem(
        icon: Icons.description_outlined,
        title: 'E-Surat',
        color: const Color(0xFFE8F3EB),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => LetterRequestPage(user: user),
          ),
        ),
      ),
      _ServiceItem(
        icon: Icons.handyman_outlined,
        title: 'Pinjam Alat',
        color: const Color(0xFFFFF1E5),
        onTap: () => onNavigate(2),
      ),
      _ServiceItem(
        icon: Icons.person_search_outlined,
        title: 'Lapor Tamu',
        color: const Color(0xFFEAEFFF),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GuestBookPage(user: user),
          ),
        ),
      ),
      _ServiceItem(
        icon: Icons.forum_outlined,
        title: 'Aspirasi',
        color: const Color(0xFFFFF4DC),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AspirasiPage(
              user: user,
              onOpenProfile: () {
                Navigator.of(context).pop();
                onNavigate(4);
              },
            ),
          ),
        ),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: services.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 9,
        mainAxisSpacing: 9,
        childAspectRatio: 0.88,
      ),
      itemBuilder: (context, index) {
        final item = services[index];

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: item.onTap,
            borderRadius: BorderRadius.circular(15),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 3,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFE5EEE8)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      item.icon,
                      color: _green,
                      size: 21,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: _text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ✅ Method Baru: _buildNewsPreview() menggantikan _buildNewsEmpty()
  Widget _buildNewsPreview() {
    return _NewsPreviewSection(
      repository: newsRepository,
      onOpenBerita: onOpenBerita,
      onOpenNewsDetail: onOpenNewsDetail,
    );
  }

  Widget _buildCommunitySlogan() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 17,
        vertical: 19,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE8FFF0),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.diversity_3_rounded,
            color: _green,
            size: 27,
          ),
          const SizedBox(height: 9),
          Text(
            'Rukun, Peduli, Terhubung',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _greenDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Bersama warga, bangun lingkungan yang lebih baik.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 9,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Lonceng notifikasi Beranda dengan jumlah belum dibaca dari server.
class _NotificationBell extends StatefulWidget {
  const _NotificationBell({this.repository});

  final NotificationRepository? repository;

  @override
  State<_NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<_NotificationBell> {
  static const Color _text = Color(0xFF17251C);
  static const Color _red = Color(0xFFC62828);

  late final NotificationRepository _repository;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        NotificationRepositoryImpl(
          NotificationRemoteDataSource(DioClient.create()),
        );
    _loadCount();
  }

  Future<void> _loadCount() async {
    try {
      final count = await GetUnreadCount(_repository)();

      if (!mounted) return;

      setState(() {
        _unreadCount = count;
      });
    } catch (_) {
      // Badge hanya tampil bila jumlah berhasil dimuat dari server.
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationListPage(repository: _repository),
      ),
    );

    if (mounted) {
      await _loadCount();
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notifikasi',
      onPressed: _openNotifications,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            color: _text,
            size: 25,
          ),
          if (_unreadCount > 0)
            Positioned(
              right: -6,
              top: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: _red,
                  borderRadius: BorderRadius.circular(20),
                ),
                constraints: const BoxConstraints(minWidth: 18),
                child: Text(
                  _unreadCount > 99 ? '99+' : '$_unreadCount',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pratinjau dua warta terbaru dari API untuk seksi Beranda.
class _NewsPreviewSection extends StatefulWidget {
  const _NewsPreviewSection({
    this.repository,
    required this.onOpenBerita,
    this.onOpenNewsDetail,
  });

  final NewsRepository? repository;
  final VoidCallback onOpenBerita;
  final ValueChanged<String>? onOpenNewsDetail;

  @override
  State<_NewsPreviewSection> createState() => _NewsPreviewSectionState();
}

class _NewsPreviewSectionState extends State<_NewsPreviewSection> {
  static const Color _green = Color(0xFF107C41);
  static const Color _mint = Color(0xFFE8FFF0);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _border = Color(0xFFBDEFD2);

  late final NewsRepository _repository;
  late Future<List<NewsArticle>> _future;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        NewsRepositoryImpl(NewsRemoteDataSource(DioClient.create()));
    _future = _load();
  }

  Future<List<NewsArticle>> _load() {
    return GetNews(_repository)(status: 'TERBIT', limit: 2);
  }

  IconData _iconFor(String kategori) {
    switch (kategori) {
      case 'Keamanan':
        return Icons.security_rounded;
      case 'Kerja Bakti':
        return Icons.volunteer_activism_rounded;
      case 'Lingkungan':
        return Icons.eco_rounded;
      case 'Kabar Duka':
        return Icons.favorite_rounded;
      default:
        return Icons.campaign_rounded;
    }
  }

  String _categoryLabel(String kategori) {
    if (kategori == 'Pengumuman') return 'PENGUMUMAN RT';
    return kategori.toUpperCase();
  }

  Widget _card(NewsArticle article) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            if (widget.onOpenNewsDetail != null) {
              widget.onOpenNewsDetail!.call(article.id);
            } else {
              widget.onOpenBerita();
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFE5EEE8),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _iconFor(article.kategori),
                    color: _green,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _categoryLabel(article.kategori),
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          color: _green,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        article.judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        article.konten,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          height: 1.4,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusCard(String message, {bool showRetry = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EEE8)),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _muted,
              height: 1.5,
            ),
          ),
          if (showRetry) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _future = _load();
                });
              },
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba Lagi'),
              style: TextButton.styleFrom(foregroundColor: _green),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<NewsArticle>>(
      future: _future,
      builder: (context, snapshot) {
        final Widget content;

        if (snapshot.connectionState == ConnectionState.waiting) {
          content = const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(
              child: CircularProgressIndicator(color: _green),
            ),
          );
        } else if (snapshot.hasError) {
          content = _statusCard('Warta belum dapat dimuat.', showRetry: true);
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          content = _statusCard('Belum ada warta terbaru.');
        } else {
          content = Column(
            children: [
              for (final article in snapshot.data!) _card(article),
            ],
          );
        }

        return Column(
          children: [
            content,
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: widget.onOpenBerita,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _green,
                  side: const BorderSide(color: _border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Lihat Semua Warta',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ServiceItem {
  const _ServiceItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;
}
