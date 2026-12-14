import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../../attendance/data/datasources/attendance_remote_datasource.dart';
import '../../../attendance/domain/entities/attendance_record.dart';
import '../../data/datasources/reward_remote_datasource.dart';
import '../../data/models/reward_model.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({
    super.key,
    required this.user,
    this.dataSource,
    this.attendanceDataSource,
  });

  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final RewardRemoteDataSource? dataSource;
  final AttendanceRemoteDataSource? attendanceDataSource;

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  static const Color _green = Color(0xFF006130);
  static const Color _background = Color(0xFFFAF8FF);
  static const Color _text = Color(0xFF131B2E);
  static const Color _muted = Color(0xFF667085);
  static const Color _line = Color(0xFFE7EAF2);
  static const Color _softGreen = Color(0xFFE8F8ED);
  static const Color _softAmber = Color(0xFFFFF6E8);
  static const Color _softRed = Color(0xFFFFF1F1);

  static const List<Map<String, String>> _badgeCatalog = [
    {
      'key': 'RELAWAN_AKTIF',
      'label': 'Relawan Aktif',
      'description': '5 kegiatan layak terverifikasi • 10 poin',
      'requiredCount': '5',
      'points': '10',
    },
    {
      'key': 'SAHABAT_LINGKUNGAN',
      'label': 'Sahabat Lingkungan',
      'description': '10 kegiatan layak terverifikasi • 20 poin',
      'requiredCount': '10',
      'points': '20',
    },
    {
      'key': 'PAHLAWAN_GOTONG_ROYONG',
      'label': 'Pahlawan Gotong Royong',
      'description': '20 kegiatan layak terverifikasi • 40 poin',
      'requiredCount': '20',
      'points': '40',
    },
    {
      'key': 'WARGA_KONSISTEN',
      'label': 'Warga Konsisten',
      'description': '3 kegiatan layak berturut-turut sesuai jadwal',
    },
  ];

  late final RewardRemoteDataSource _rewardDataSource;
  late final AttendanceRemoteDataSource _attendanceDataSource;

  bool _isLoading = true;
  String? _errorMessage;
  MyRewards? _myRewards;
  List<RewardContribution> _pending = const [];
  List<PublicRewardSummary> _publicSummaries = const [];
  List<AttendanceRecord> _unsubmittedAttendances = const [];
  String? _busyContributionId;
  String? _busyAttendanceId;

  Map<String, dynamic> get user => widget.user;

  String get _role {
    final role = user['role']?.toString().trim();
    return role == null || role.isEmpty ? 'WARGA' : role;
  }

  /// Keputusan MVP: verifikasi Rewards hanya Ketua RT. Cakupan Koordinator
  /// belum ditetapkan, sehingga Koordinator tidak diberi akses antrean.
  bool get _isVerifier => _role == 'KETUA_RT';
  bool get _canSubmit => _role == 'WARGA';

  @override
  void initState() {
    super.initState();
    _rewardDataSource =
        widget.dataSource ?? RewardRemoteDataSource(DioClient.create());
    _attendanceDataSource = widget.attendanceDataSource ??
        AttendanceRemoteDataSource(DioClient.create());
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final myRewards = await _rewardDataSource.getMyRewards();
      if (!mounted) return;

      var pending = const <RewardContribution>[];
      if (_isVerifier) {
        try {
          pending = await _rewardDataSource.getPendingContributions();
        } catch (_) {
          pending = const [];
        }
        if (!mounted) return;
      }

      var unsubmitted = const <AttendanceRecord>[];
      if (_canSubmit) {
        try {
          final attendances = await _attendanceDataSource.getAttendances();
          final submittedIds =
              myRewards.contributions.map((item) => item.attendanceId).toSet();
          unsubmitted = attendances
              .where(
                (item) =>
                    item.eventRewardsEligible &&
                    !submittedIds.contains(item.id),
              )
              .toList(growable: false);
        } catch (_) {
          unsubmitted = const [];
        }
        if (!mounted) return;
      }

      var publicSummaries = const <PublicRewardSummary>[];
      if (_isVerifier) {
        try {
          publicSummaries = await _rewardDataSource.getPublicSummaries();
        } catch (_) {
          publicSummaries = const [];
        }
        if (!mounted) return;
      }

      setState(() {
        _myRewards = myRewards;
        _pending = pending;
        _unsubmittedAttendances = unsubmitted;
        _publicSummaries = publicSummaries;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = _messageFromError(error);
      });
    }
  }

  String _messageFromError(Object error) {
    if (error is DioException) {
      final serverMessage = error.response?.data is Map
          ? (error.response?.data['message']?.toString())
          : null;

      if (error.response?.statusCode == 401) {
        return 'Sesi kamu sudah berakhir. Silakan login kembali.';
      }
      if (serverMessage != null && serverMessage.isNotEmpty) {
        return serverMessage;
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return 'Tidak dapat terhubung ke server SapuLidi. '
            'Pastikan backend berjalan lalu coba lagi.';
      }
    }

    return 'Data Rewards belum dapat dimuat. Silakan coba lagi.';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(fontSize: 12)),
        backgroundColor: _green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _submitAttendance(AttendanceRecord attendance) async {
    if (_busyAttendanceId != null) return;

    setState(() => _busyAttendanceId = attendance.id);

    try {
      await _rewardDataSource.createContribution(attendance.id);
      _showMessage('Pengajuan kontribusi Rewards berhasil dibuat.');
      await _loadData();
    } catch (error) {
      _showMessage(_messageFromError(error));
    } finally {
      if (mounted) {
        setState(() => _busyAttendanceId = null);
      }
    }
  }

  Future<bool?> _confirmVerify(RewardContribution contribution) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Terima Kontribusi?'),
        content: Text(
          '${contribution.namaWarga ?? 'Warga'} akan memperoleh '
          '2 poin untuk kegiatan ${contribution.eventJudul ?? 'ini'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _green),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Terima'),
          ),
        ],
      ),
    );
  }

  Future<void> _verify(RewardContribution contribution) async {
    if (_busyContributionId != null) return;

    final confirmed = await _confirmVerify(contribution);
    if (confirmed != true || !mounted) return;

    setState(() => _busyContributionId = contribution.id);

    try {
      await _rewardDataSource.verifyContribution(
        contribution.id,
        'VERIFIED',
      );
      _showMessage('Kontribusi terverifikasi. Warga memperoleh 2 poin.');
      await _loadData();
    } catch (error) {
      _showMessage(_messageFromError(error));
    } finally {
      if (mounted) {
        setState(() => _busyContributionId = null);
      }
    }
  }

  Future<void> _reject(RewardContribution contribution) async {
    if (_busyContributionId != null) return;

    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectReasonDialog(),
    );
    if (reason == null || reason.trim().isEmpty || !mounted) return;

    setState(() => _busyContributionId = contribution.id);

    try {
      await _rewardDataSource.verifyContribution(
        contribution.id,
        'REJECTED',
        reason: reason,
      );
      _showMessage('Pengajuan kontribusi ditolak.');
      await _loadData();
    } catch (error) {
      _showMessage(_messageFromError(error));
    } finally {
      if (mounted) {
        setState(() => _busyContributionId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: Text(
          'Rewards & Badges',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        color: _green,
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(13, 14, 13, 28),
          children: [
            if (_isLoading)
              _messageCard('Memuat Rewards...')
            else if (_errorMessage != null)
              _errorCard()
            else if (_myRewards != null) ...[
              _summaryCard(_myRewards!.summary),
              const SizedBox(height: 15),
              _badgesCard(_myRewards!.summary),
              const SizedBox(height: 15),
              _giftCatalogCard(),
              if (_isVerifier) ...[
                const SizedBox(height: 15),
                _pendingCard(),
              ],
              if (_canSubmit && _unsubmittedAttendances.isNotEmpty) ...[
                const SizedBox(height: 15),
                _unsubmittedCard(),
              ],
              const SizedBox(height: 15),
              _contributionsCard(_myRewards!.contributions),
              const SizedBox(height: 15),
              _ledgerCard(_myRewards!.ledger),
              if (_isVerifier) ...[
                const SizedBox(height: 15),
                _publicCard(),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _messageCard(String text) {
    return _card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Center(child: Text(text, style: _bodyStyle)),
      ),
    );
  }

  Widget _errorCard() {
    return _card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.red),
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: _bodyStyle,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadData,
              style: FilledButton.styleFrom(backgroundColor: _green),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(RewardSummary summary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF006130), Color(0xFF107C41)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TOTAL POIN KONTRIBUSI',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: const Color(0xFFBFF3CF),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${summary.totalPoints} poin',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _summaryMiniChip(
                '${summary.verifiedCount} terverifikasi',
              ),
              _summaryMiniChip('${summary.pendingCount} menunggu'),
              _summaryMiniChip('${summary.rejectedCount} ditolak'),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Setiap kegiatan gotong royong layak yang terverifikasi bernilai 2 poin.',
            style: GoogleFonts.inter(
              fontSize: 11,
              height: 1.5,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryMiniChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _badgesCard(RewardSummary summary) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Badge Saya', Icons.emoji_events_outlined),
          const SizedBox(height: 10),
          if (summary.badges.isEmpty)
            Text(
              'Belum ada badge. Badge pertama Relawan Aktif diperoleh pada 5 kegiatan layak terverifikasi (setara 10 poin).',
              style: _bodyStyle,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: summary.badges.map(_badgeChip).toList(),
            ),
          const SizedBox(height: 16),
          Text(
            'Katalog Badge',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 8),
          for (final badge in _badgeCatalog)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    summary.hasBadge(badge['key']!)
                        ? Icons.verified_rounded
                        : Icons.lock_outline_rounded,
                    size: 18,
                    color: summary.hasBadge(badge['key']!) ? _green : _muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          badge['label']!,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _text,
                          ),
                        ),
                        Text(
                          badge['description']!,
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: _muted,
                          ),
                        ),
                        if (badge['requiredCount'] != null) ...[
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (summary.verifiedCount /
                                      int.parse(badge['requiredCount']!))
                                  .clamp(0, 1)
                                  .toDouble(),
                              minHeight: 6,
                              backgroundColor: _line,
                              color: _green,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${summary.verifiedCount.clamp(0, int.parse(badge['requiredCount']!))} dari ${badge['requiredCount']} kegiatan • ${badge['points']} poin',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: _muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _giftCatalogCard() {
    const gifts = <({
      IconData icon,
      String name,
      String description,
      String category,
      int pointsPrice,
      bool isPartner
    })>[
      (
        icon: Icons.fastfood_rounded,
        name: 'Jajanan Sehat',
        description: 'Contoh: susu, roti gandum, yoghurt, dan camilan sehat.',
        category: 'Fase 2 • RT/RW',
        pointsPrice: 2,
        isPartner: false,
      ),
      (
        icon: Icons.eco_rounded,
        name: 'Buah Segar',
        description: 'Contoh: apel, jeruk, pisang, dan buah musiman.',
        category: 'Fase 2 • RT/RW',
        pointsPrice: 4,
        isPartner: false,
      ),
      (
        icon: Icons.shopping_basket_rounded,
        name: 'Paket Makanan Sehat',
        description: 'Paket berisi kombinasi makanan dan bahan pangan bergizi.',
        category: 'Fase 2 • RT/RW',
        pointsPrice: 8,
        isPartner: false,
      ),
      (
        icon: Icons.local_offer_rounded,
        name: 'Voucher Diskon Sembako',
        description:
            'Voucher diskon untuk pembelian kebutuhan pokok di toko atau mitra terdekat.',
        category: 'Fase 3 • Butuh Mitra',
        pointsPrice: 10,
        isPartner: true,
      ),
      (
        icon: Icons.storefront_rounded,
        name: 'Voucher Mitra',
        description:
            'Contoh: voucher pembelian minyak goreng, beras, atau kebutuhan pokok lainnya dari mitra.',
        category: 'Fase 3 • Butuh Mitra',
        pointsPrice: 12,
        isPartner: true,
      ),
    ];

    return KeyedSubtree(
      key: const Key('gift-catalog-card'),
      child: _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Hadiah untuk Warga',
              Icons.card_giftcard_rounded,
            ),
            const SizedBox(height: 8),
            Text(
              'Katalog apresiasi yang direncanakan untuk warga atas '
              'kontribusi gotong royong.',
              style: _bodyStyle,
            ),
            const SizedBox(height: 12),
            for (final gift in gifts)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: gift.isPartner
                      ? const Color(0xFFFFFBF2)
                      : const Color(0xFFFBFCFE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: gift.isPartner ? const Color(0xFFF2D9AC) : _line,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: gift.isPartner
                            ? const Color(0xFFFFF1D6)
                            : _softGreen,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        gift.icon,
                        size: 22,
                        color:
                            gift.isPartner ? const Color(0xFF966000) : _green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            gift.name,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: _text,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            gift.description,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              height: 1.45,
                              color: _muted,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: gift.isPartner
                                      ? const Color(0xFFFFF1D6)
                                      : _softGreen,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  gift.category,
                                  style: GoogleFonts.inter(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: gift.isPartner
                                        ? const Color(0xFF966000)
                                        : _green,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _green,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${gift.pointsPrice} poin',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              'Katalog ini masih berupa program hadiah yang direncanakan. '
              'Harga penukaran sudah ditetapkan, tetapi stok dan mekanisme '
              'pengambilan akan ditentukan kemudian. Poin tidak dikurangi '
              'sebelum penukaran benar-benar diproses.',
              style: _bodyStyle,
            ),
            const SizedBox(height: 6),
            Text(
              'Voucher mitra memerlukan kerja sama dengan toko atau mitra '
              'lokal; saat ini belum ada mitra yang diklaim tersedia.',
              style: _bodyStyle,
            ),
          ],
        ),
      ),
    );
  }

  Widget _pendingCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
              'Antrean Verifikasi Ketua RT', Icons.fact_check_rounded),
          const SizedBox(height: 10),
          if (_pending.isEmpty)
            Text('Tidak ada pengajuan yang menunggu verifikasi.',
                style: _bodyStyle)
          else
            for (final contribution in _pending)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBFCFE),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contribution.namaWarga ?? 'Warga',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      contribution.eventJudul ?? 'Kegiatan warga',
                      style: _bodyStyle,
                    ),
                    Text(
                      'Absen ${_formatDateTime(contribution.waktuAbsen)}',
                      style: GoogleFonts.inter(fontSize: 10, color: _muted),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _busyContributionId == null
                                ? () => _reject(contribution)
                                : null,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFB42318),
                              side: const BorderSide(
                                color: Color(0xFFF0B8B2),
                              ),
                            ),
                            child: const Text('Tolak'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: _busyContributionId == null
                                ? () => _verify(contribution)
                                : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: _green,
                            ),
                            child: Text(
                              _busyContributionId == contribution.id
                                  ? 'Memproses...'
                                  : 'Terima',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _unsubmittedCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            'Absensi Layak yang Belum Diajukan',
            Icons.assignment_turned_in_outlined,
          ),
          const SizedBox(height: 10),
          for (final attendance in _unsubmittedAttendances)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _softGreen,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          attendance.eventJudul ?? 'Kegiatan layak Rewards',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _text,
                          ),
                        ),
                        Text(
                          'Absen ${_formatDateTime(attendance.waktuAbsen)}',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: _muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _busyAttendanceId == null
                        ? () => _submitAttendance(attendance)
                        : null,
                    style: FilledButton.styleFrom(backgroundColor: _green),
                    child: Text(
                      _busyAttendanceId == attendance.id
                          ? 'Mengirim...'
                          : 'Ajukan',
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _contributionsCard(List<RewardContribution> contributions) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Riwayat Kontribusi Saya', Icons.history_rounded),
          const SizedBox(height: 10),
          if (contributions.isEmpty)
            Text(
              'Belum ada pengajuan kontribusi. Absensi pada kegiatan kerja bakti yang layak akan menjadi pengajuan Rewards.',
              style: _bodyStyle,
            )
          else
            for (final contribution in contributions)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            contribution.eventJudul ?? 'Kegiatan warga',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _text,
                            ),
                          ),
                          Text(
                            'Diajukan ${_formatDateTime(contribution.createdAt)}',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: _muted,
                            ),
                          ),
                          if (contribution.namaVerifikator != null)
                            Text(
                              'Diverifikasi ${contribution.namaVerifikator} • ${_formatDateTime(contribution.verifiedAt)}',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: _muted,
                              ),
                            ),
                          if (contribution.decisionReason != null &&
                              contribution.decisionReason!.isNotEmpty)
                            Text(
                              'Alasan: ${contribution.decisionReason}',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: _muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _statusChip(contribution),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _ledgerCard(List<RewardLedgerEntry> ledger) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Ledger Poin', Icons.receipt_long_rounded),
          const SizedBox(height: 10),
          if (ledger.isEmpty)
            Text('Belum ada poin tercatat di ledger.', style: _bodyStyle)
          else
            for (final entry in ledger)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.description,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _text,
                            ),
                          ),
                          Text(
                            _formatDateTime(entry.createdAt),
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: _muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '+${entry.points} poin',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _green,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _publicCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Ringkasan Komunitas', Icons.groups_rounded),
          const SizedBox(height: 4),
          Text(
            'Khusus Ketua RT. Daftar ini tidak disusun sebagai peringkat.',
            style: GoogleFonts.inter(fontSize: 10, color: _muted),
          ),
          const SizedBox(height: 10),
          if (_publicSummaries.isEmpty)
            Text('Ringkasan komunitas belum tersedia.', style: _bodyStyle)
          else
            for (final summary in _publicSummaries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            summary.nama,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _text,
                            ),
                          ),
                        ),
                        Text(
                          '${summary.totalPoints} poin',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _green,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${summary.verifiedCount} kegiatan terverifikasi',
                      style: GoogleFonts.inter(fontSize: 10, color: _muted),
                    ),
                    if (summary.badges.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: summary.badges.map(_badgeChip).toList(),
                      ),
                    ],
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _green),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
        ),
      ],
    );
  }

  Widget _badgeChip(RewardBadge badge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: _softGreen,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events_outlined, size: 13, color: _green),
          const SizedBox(width: 5),
          Text(
            badge.label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(RewardContribution contribution) {
    final Color background;
    final Color foreground;

    switch (contribution.status) {
      case 'VERIFIED':
        background = _softGreen;
        foreground = const Color(0xFF0B7A3B);
        break;
      case 'REJECTED':
        background = _softRed;
        foreground = const Color(0xFFB42318);
        break;
      default:
        background = _softAmber;
        foreground = const Color(0xFF966000);
    }

    final label = contribution.isVerified
        ? '${contribution.statusLabel} • +${contribution.pointsAwarded}'
        : contribution.statusLabel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17251C).withValues(alpha: 0.055),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  TextStyle get _bodyStyle => GoogleFonts.inter(
        fontSize: 11,
        height: 1.5,
        color: _muted,
      );

  String _formatDate(DateTime? date) {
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

  String _formatDateTime(DateTime? date) {
    if (date == null) return '-';

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '${_formatDate(date)} • $hour:$minute';
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog();

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  late final TextEditingController _controller = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _controller.text.trim();

    if (reason.isEmpty) {
      setState(() => _errorMessage = 'Alasan penolakan wajib diisi.');
      return;
    }

    Navigator.pop(context, reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tolak Kontribusi'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Jelaskan alasan penolakan. Penolakan bersifat final untuk absensi tersebut.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: 'Alasan penolakan',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              errorText: _errorMessage,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFB42318),
          ),
          onPressed: _submit,
          child: const Text('Tolak Kontribusi'),
        ),
      ],
    );
  }
}
