import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/entities/loan_request.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../../domain/usecases/get_my_loans.dart';
import '../../domain/usecases/update_loan_status.dart';

class LoanHistoryPage extends StatefulWidget {
  const LoanHistoryPage({
    super.key,
    required this.repository,
    required this.viewerRole,
    required this.isStaffView,
    required this.title,
  });

  final InventoryRepository repository;
  final String viewerRole;
  final bool isStaffView;
  final String title;

  @override
  State<LoanHistoryPage> createState() => _LoanHistoryPageState();
}

class _LoanHistoryPageState extends State<LoanHistoryPage> {
  static const Color _green = Color(0xFF006130);
  static const Color _greenLight = Color(0xFFEAF5EE);
  static const Color _background = Color(0xFFF6F8F6);
  static const Color _textDark = Color(0xFF202820);
  static const Color _textMuted = Color(0xFF788078);
  static const Color _border = Color(0xFFE4EAE5);
  static const Color _orange = Color(0xFFE58A26);

  late final GetMyLoans _getMyLoans;
  late final UpdateLoanStatus _updateLoanStatus;

  List<LoanRequest> _loans = const [];
  bool _loading = true;
  String? _error;
  String? _processingLoanId;

  bool get _canApprove => widget.viewerRole == 'KETUA_RT' && widget.isStaffView;

  @override
  void initState() {
    super.initState();
    _getMyLoans = GetMyLoans(widget.repository);
    _updateLoanStatus = UpdateLoanStatus(widget.repository);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final loans = await _getMyLoans();

      if (!mounted) return;

      setState(() {
        _loans = loans;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _errorMessage(error);
      });
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      final data = error.response?.data;
      final serverMessage = data is Map ? data['message']?.toString() : null;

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
    }

    final message = error.toString().replaceFirst('Exception: ', '').trim();

    if (message.isNotEmpty && message != 'Exception') {
      return message;
    }

    return 'Daftar peminjaman belum dapat dimuat. Silakan coba lagi.';
  }

  Future<void> _changeStatus(LoanRequest loan, String status) async {
    final label = switch (status) {
      'DISETUJUI' => 'menyetujui',
      'DITOLAK' => 'menolak',
      'DIKEMBALIKAN' => 'menerima pengembalian',
      _ => 'mengubah',
    };

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Konfirmasi',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'Yakin ingin $label permohonan '
            '${loan.assetNama ?? 'aset'} sejumlah '
            '${loan.jumlahPinjam}?',
            style: GoogleFonts.inter(fontSize: 12, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(backgroundColor: _green),
              child: const Text('Ya, Lanjutkan'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _processingLoanId = loan.id;
    });

    try {
      await _updateLoanStatus(loan.id, status);

      if (!mounted) return;

      setState(() {
        _processingLoanId = null;
      });

      _showMessage('Status peminjaman berhasil diperbarui.');
      await _load();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _processingLoanId = null;
      });

      _showMessage(_errorMessage(error), isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(fontSize: 12),
        ),
        backgroundColor: isError ? Colors.red.shade700 : _green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'DIAJUKAN':
        return _orange;
      case 'DISETUJUI':
        return _green;
      case 'DITOLAK':
        return Colors.red.shade700;
      case 'DIKEMBALIKAN':
        return const Color(0xFF3B5BA9);
      default:
        return _textMuted;
    }
  }

  Color _statusBackground(String status) {
    switch (status) {
      case 'DIAJUKAN':
        return const Color(0xFFFFF2DB);
      case 'DISETUJUI':
        return _greenLight;
      case 'DITOLAK':
        return const Color(0xFFFFF1F0);
      case 'DIKEMBALIKAN':
        return const Color(0xFFEEF2FC);
      default:
        return _background;
    }
  }

  String _formatDate(DateTime date) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: _textDark,
          ),
        ),
        title: Text(
          widget.title,
          style: GoogleFonts.plusJakartaSans(
            color: _textDark,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded, color: _textDark),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: _green,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _loans.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          const Center(
            child: CircularProgressIndicator(color: _green),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Memuat data peminjaman...',
              style: GoogleFonts.inter(fontSize: 11, color: _textMuted),
            ),
          ),
        ],
      );
    }

    if (_error != null && _loans.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          const Icon(Icons.cloud_off_rounded, size: 44, color: _orange),
          const SizedBox(height: 12),
          Text(
            'Peminjaman belum dapat dimuat',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              color: _textDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _error ?? 'Silakan coba lagi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: _textMuted,
              fontSize: 11,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }

    if (_loans.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              color: _greenLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_outlined,
              color: _green,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            widget.isStaffView
                ? 'Belum Ada Permohonan'
                : 'Belum Ada Peminjaman',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              color: _textDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.isStaffView
                ? 'Permohonan peminjaman warga akan muncul di sini.'
                : 'Ajukan peminjaman barang dari katalog inventaris.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: _textMuted,
              fontSize: 11,
              height: 1.6,
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        if (_error != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF2DB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _error!,
              style: GoogleFonts.inter(fontSize: 10, color: _orange),
            ),
          ),
        ],
        ..._loans.map(_buildLoanCard),
      ],
    );
  }

  Widget _buildLoanCard(LoanRequest loan) {
    final statusColor = _statusColor(loan.status);
    final isProcessing = _processingLoanId == loan.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  loan.assetNama ?? 'Aset inventaris',
                  style: GoogleFonts.plusJakartaSans(
                    color: _textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _statusBackground(loan.status),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  loan.statusLabel,
                  style: GoogleFonts.plusJakartaSans(
                    color: statusColor,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${loan.jumlahPinjam} unit â€¢ '
            '${_formatDate(loan.tanggalMulai)} - '
            '${_formatDate(loan.tanggalSelesai)} '
            '(${loan.durasi} hari)',
            style: GoogleFonts.inter(
              color: _textMuted,
              fontSize: 10,
              height: 1.5,
            ),
          ),
          if (loan.assetKategori != null && loan.assetKategori!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              loan.assetKategori!,
              style: GoogleFonts.inter(
                color: _textMuted,
                fontSize: 9,
              ),
            ),
          ],
          if (widget.isStaffView && loan.namaPemohon != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 14,
                  color: _green,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${loan.namaPemohon} â€¢ ${loan.alamatPemohon}',
                    style: GoogleFonts.inter(
                      color: _textDark,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
            if (loan.noHpPemohon != null && loan.noHpPemohon!.isNotEmpty) ...[
              const SizedBox(height: 3),
              Row(
                children: [
                  const Icon(
                    Icons.phone_outlined,
                    size: 14,
                    color: _green,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    loan.noHpPemohon!,
                    style: GoogleFonts.inter(
                      color: _textMuted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ],
          if (isProcessing) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(color: _green),
          ],
          if (_canApprove && loan.canBeManaged) ...[
            const SizedBox(height: 12),
            Container(height: 1, color: _border),
            const SizedBox(height: 10),
            if (loan.isPending)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isProcessing
                          ? null
                          : () => _changeStatus(loan, 'DITOLAK'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                        side: BorderSide(color: Colors.red.shade200),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: isProcessing
                          ? null
                          : () => _changeStatus(loan, 'DISETUJUI'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Setujui'),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isProcessing
                      ? null
                      : () => _changeStatus(loan, 'DIKEMBALIKAN'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.assignment_turned_in_outlined),
                  label: const Text('Tandai Dikembalikan'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
