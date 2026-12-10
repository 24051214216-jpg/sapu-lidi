import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/finance_remote_datasource.dart';
import '../../data/models/finance_summary_model.dart';

class FinancePage extends StatefulWidget {
  const FinancePage({
    super.key,
    required this.user,
  });

  final Map<String, dynamic> user;

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  static const Color _green = Color(0xFF006130);
  static const Color _greenLight = Color(0xFF107C41);
  static const Color _background = Color(0xFFFAF8FF);
  static const Color _text = Color(0xFF131B2E);
  static const Color _muted = Color(0xFF667085);
  static const Color _line = Color(0xFFE7EAF2);
  static const Color _softGreen = Color(0xFFE8F8ED);
  static const Color _softBlue = Color(0xFFEAF3FF);

  late final FinanceRemoteDataSource _financeDataSource;
  FinanceSummary? _summary;
  bool _isLoading = true;
  String? _errorMessage;

  Map<String, dynamic> get user => widget.user;

  @override
  void initState() {
    super.initState();
    _financeDataSource = FinanceRemoteDataSource(DioClient.create());
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final summary = await _financeDataSource.getSummary();

      if (!mounted) return;

      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = _messageFromDioError(error);
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Data keuangan belum dapat dimuat. '
            'Periksa koneksi lalu coba lagi.';
      });
    }
  }

  String _messageFromDioError(DioException error) {
    final statusCode = error.response?.statusCode;
    final serverMessage = error.response?.data is Map
        ? (error.response?.data['message']?.toString())
        : null;

    if (statusCode == 401) {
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

    return 'Data keuangan belum dapat dimuat. Silakan coba lagi.';
  }

  String _userValue(String key) {
    final value = user[key]?.toString().trim();

    if (value == null || value.isEmpty) {
      return '';
    }

    return value;
  }

  String get _residentName {
    return _userValue('nama').isEmpty ? 'Warga SapuLidi' : _userValue('nama');
  }

  String get _residentAddress {
    final parts = <String>[];

    final blok = _userValue('blokRumah');
    final rumah = _userValue('noRumah');
    final rt = _userValue('rt');
    final rw = _userValue('rw');

    if (blok.isNotEmpty) {
      parts.add('Blok $blok');
    }

    if (rumah.isNotEmpty) {
      parts.add('No. $rumah');
    }

    if (rt.isNotEmpty) {
      parts.add('RT $rt');
    }

    if (rw.isNotEmpty) {
      parts.add('RW $rw');
    }

    return parts.isEmpty ? 'Data alamat belum tersedia' : parts.join(' • ');
  }

  String get _communityLabel {
    final rt = _userValue('rt');
    final rw = _userValue('rw');

    if (rt.isEmpty && rw.isEmpty) {
      return 'GOTONG ROYONG WARGA';
    }

    final parts = <String>[];

    if (rt.isNotEmpty) {
      parts.add('RT $rt');
    }

    if (rw.isNotEmpty) {
      parts.add('RW $rw');
    }

    return 'GOTONG ROYONG ${parts.join(' / ')}';
  }

  void _showUnavailableDialog(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(
            Icons.info_outline_rounded,
            color: _green,
            size: 35,
          ),
          title: Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          content: Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.6,
              color: _muted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
    );
  }

  BoxDecoration _cardDecoration({
    double radius = 22,
  }) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _line.withValues(alpha: 0.75)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF17251C).withValues(alpha: 0.055),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  TextStyle get _sectionTitle => GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: _text,
      );

  TextStyle get _bodyStyle => GoogleFonts.inter(
        fontSize: 11,
        height: 1.5,
        color: _muted,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _background,
      child: RefreshIndicator(
        color: _green,
        onRefresh: _loadSummary,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(13, 14, 13, 28),
          children: [
            _buildCommunityCard(),
            const SizedBox(height: 15),
            if (_isLoading)
              _buildLoadingCard()
            else if (_errorMessage != null)
              _buildErrorCard()
            else ...[
              _buildBillCard(context),
              const SizedBox(height: 15),
              _buildCashTransparencyCard(context),
              const SizedBox(height: 17),
              _buildPaymentHistory(),
            ],
            const SizedBox(height: 17),
            _buildHelpCard(context),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: _green,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Memuat data keuangan...',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: Color(0xFFB54708),
            size: 32,
          ),
          const SizedBox(height: 9),
          Text(
            'Data keuangan belum tersedia',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _errorMessage ?? 'Silakan coba lagi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10,
              height: 1.5,
              color: _muted,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loadSummary,
            style: OutlinedButton.styleFrom(
              foregroundColor: _green,
              side: const BorderSide(color: _green),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(
              'Coba lagi',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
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

  // ============================================================
  // KARTU INFORMASI WARGA
  // ============================================================

  Widget _buildCommunityCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF006130),
            Color(0xFF107C41),
            Color(0xFF26975B),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF96F7AF),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _communityLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: const Color(0xFFB6FFC5),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Iuran Tepat Waktu, Warga Tenang',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Warga: $_residentName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: const Color(0xFFD9FBE3),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _residentAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: const Color(0xFFD9FBE3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 67,
            height: 67,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              size: 36,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TAGIHAN DAN RINCIAN IURAN
  // ============================================================

  Widget _buildBillCard(BuildContext context) {
    final summary = _summary;
    final aktif = summary?.tagihanAktif;
    final tagihan = summary?.tagihan ?? const <InvoiceSummary>[];

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(radius: 23),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                size: 19,
                color: _muted,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Periode Tagihan',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: _muted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      aktif?.periode ?? 'Tidak ada tagihan aktif',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                  ],
                ),
              ),
              if (aktif != null)
                _statusChip(
                  label: aktif.statusLabel,
                  color: _invoiceChipColor(aktif.status),
                  textColor: _invoiceChipTextColor(aktif.status),
                )
              else
                _statusChip(
                  label: 'Lunas semua',
                  color: const Color(0xFFE8F8ED),
                  textColor: const Color(0xFF0B7A3B),
                ),
            ],
          ),
          const SizedBox(height: 15),

          // Total kewajiban.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F2FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total Kewajiban Iuran',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: _muted,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${tagihan.length} tagihan tercatat',
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          color: _green,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  aktif == null
                      ? _formatRupiah(0)
                      : _formatRupiah(aktif.totalTagihan),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  aktif == null
                      ? 'Semua tagihan iuran sudah lunas.'
                      : 'Tagihan ${aktif.periode} • ${aktif.statusLabel}',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Rincian iuran.
          Text(
            'Rincian Iuran',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 9),
          if (tagihan.isEmpty)
            _emptyInformation(
              icon: Icons.receipt_long_outlined,
              title: 'Belum ada tagihan iuran',
              description:
                  'Tagihan akan muncul di sini setelah bendahara '
                  'menerbitkannya.',
            )
          else
            ...tagihan.take(3).map(
                  (invoice) => Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: _invoiceRow(invoice),
                  ),
                ),
          const SizedBox(height: 7),

          // Rekening resmi.
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2FF),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: const Color(0xFFE1E6F5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_rounded,
                      color: _green,
                      size: 18,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Rekening Resmi Kas RT',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _text,
                        ),
                      ),
                    ),
                    _statusChip(
                      label: 'Belum tersedia',
                      color: const Color(0xFFE1E9F2),
                      textColor: _muted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: _muted,
                        size: 18,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Informasi rekening',
                              style: GoogleFonts.inter(
                                fontSize: 9,
                                color: _muted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Belum tersedia',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: _text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),

          // Tombol unggah bukti transfer.
          SizedBox(
            width: double.infinity,
            height: 43,
            child: FilledButton.icon(
              onPressed: () {
                _showUnavailableDialog(
                  context,
                  title: 'Unggah Bukti Transfer',
                  message: 'Unggah bukti transfer belum tersedia pada versi ini. '
                      'Untuk sementara, setorkan pembayaran langsung ke '
                      'bendahara RT.',
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              icon: const Icon(
                Icons.upload_file_rounded,
                size: 17,
              ),
              label: Text(
                'Upload Bukti Transfer Manual',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TRANSPARANSI KAS RT
  // ============================================================

  Widget _buildCashTransparencyCard(BuildContext context) {
    final kas = _summary?.kas;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: _softBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Color(0xFF2678B9),
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transparansi Kas RT',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Ringkasan pemasukan dan pengeluaran lingkungan',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),
              _statusChip(
                label: 'Kas RT',
                color: const Color(0xFFEAF3FF),
                textColor: const Color(0xFF2678B9),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _cashMetric(
                  icon: Icons.south_rounded,
                  label: 'Masuk',
                  value: kas == null ? '-' : _formatRupiah(kas.totalMasuk),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _cashMetric(
                  icon: Icons.north_rounded,
                  label: 'Keluar',
                  value: kas == null ? '-' : _formatRupiah(kas.totalKeluar),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),

          // Saldo kas lingkungan.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 37,
                  height: 37,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    color: _green,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saldo Kas Lingkungan',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: _text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        kas == null
                            ? 'Data kas belum tersedia.'
                            : _formatRupiah(kas.saldo),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 40,
            child: OutlinedButton.icon(
              onPressed: () {
                _showUnavailableDialog(
                  context,
                  title: 'Laporan Kas RT',
                  message: 'Unduhan PDF laporan kas belum tersedia '
                      'pada versi ini. Ringkasan kas tetap dapat dilihat '
                      'langsung di halaman ini.',
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: _green,
                backgroundColor: const Color(0xFFF7F8FF),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(
                Icons.download_for_offline_outlined,
                size: 17,
              ),
              label: Text(
                'Unduh PDF Laporan Kas RT',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cashMetric({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2FF),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 15,
                color: _green,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: _muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RIWAYAT PEMBAYARAN
  // ============================================================

  Widget _buildPaymentHistory() {
    final pembayaran =
        _summary?.pembayaran ?? const <PaymentSummary>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Riwayat Pembayaran',
                  style: _sectionTitle,
                ),
              ),
              Text(
                '${pembayaran.length} transaksi',
                style: GoogleFonts.inter(
                  fontSize: 9,
                  color: _green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: _cardDecoration(radius: 18),
          child: pembayaran.isEmpty
              ? _emptyInformation(
                  icon: Icons.receipt_long_outlined,
                  title: 'Belum ada pembayaran',
                  description: 'Riwayat pembayaran iuran akan muncul di sini '
                      'setelah kamu mengirim bukti transfer.',
                )
              : Column(
                  children: pembayaran
                      .map(
                        (payment) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _paymentRow(payment),
                        ),
                      )
                      .toList(growable: false),
                ),
        ),
      ],
    );
  }

  Widget _invoiceRow(InvoiceSummary invoice) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_rounded,
            size: 16,
            color: _green,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              invoice.periode,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _text,
              ),
            ),
          ),
          Text(
            _formatRupiah(invoice.totalTagihan),
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(width: 8),
          _statusChip(
            label: invoice.statusLabel,
            color: _invoiceChipColor(invoice.status),
            textColor: _invoiceChipTextColor(invoice.status),
          ),
        ],
      ),
    );
  }

  Widget _paymentRow(PaymentSummary payment) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Container(
            width: 33,
            height: 33,
            decoration: const BoxDecoration(
              color: _softGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.payments_rounded,
              size: 17,
              color: _greenLight,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Iuran ${payment.periode}',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  payment.statusLabel,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formatRupiah(payment.jumlah),
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
        ],
      ),
    );
  }

  Color _invoiceChipColor(String status) {
    switch (status) {
      case 'LUNAS':
        return const Color(0xFFE8F8ED);
      case 'MENUNGGU_VERIFIKASI':
        return const Color(0xFFFFF3DB);
      default:
        return const Color(0xFFFDECEC);
    }
  }

  Color _invoiceChipTextColor(String status) {
    switch (status) {
      case 'LUNAS':
        return const Color(0xFF0B7A3B);
      case 'MENUNGGU_VERIFIKASI':
        return const Color(0xFF966000);
      default:
        return const Color(0xFFB42318);
    }
  }

  // ============================================================
  // BANTUAN BENDAHARA RT
  // ============================================================

  Widget _buildHelpCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2FF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BUTUH BANTUAN?',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: const Color(0xFF2678B9),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hubungi Bendahara RT',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Konsultasikan kendala pembayaran atau informasi '
                  'iuran lingkungan.',
                  style: _bodyStyle,
                ),
                const SizedBox(height: 11),
                OutlinedButton.icon(
                  onPressed: () {
                    _showUnavailableDialog(
                      context,
                      title: 'Kontak Bendahara RT',
                      message: 'Informasi kontak bendahara RT belum tersedia. '
                          'Silakan hubungi pengurus RT secara langsung '
                          'untuk sementara.',
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _text,
                    backgroundColor: Colors.white,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: const Icon(
                    Icons.chat_outlined,
                    size: 15,
                    color: _green,
                  ),
                  label: Text(
                    'Chat Bendahara',
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 62,
            height: 75,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: _green,
              size: 39,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KOMPONEN BANTU
  // ============================================================

  Widget _statusChip({
    required String label,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 8,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }

  Widget _emptyInformation({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _line,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: const BoxDecoration(
              color: _softGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: _greenLight,
              size: 20,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 9,
              height: 1.5,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }
}
