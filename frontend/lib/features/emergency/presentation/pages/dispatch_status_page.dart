import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/emergency_remote_datasource.dart';
import '../../data/repositories/emergency_repository_impl.dart';
import '../../domain/entities/emergency_report.dart';
import '../../domain/repositories/emergency_repository.dart';
import '../../domain/usecases/get_emergency_reports.dart';
import '../../domain/usecases/update_emergency_status.dart';

class DispatchStatusPage extends StatefulWidget {
  const DispatchStatusPage({
    super.key,
    this.user = const {},
    this.repository,
    this.initialReport,
  });

  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final EmergencyRepository? repository;

  /// Laporan yang baru dikirim atau dipilih dari daftar.
  final EmergencyReport? initialReport;

  @override
  State<DispatchStatusPage> createState() => _DispatchStatusPageState();
}

class _DispatchStatusPageState extends State<DispatchStatusPage> {
  static const Color _green = Color(0xFF107C41);
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _red = Color(0xFFC62828);
  static const Color _border = Color(0xFFDFEEE4);

  late final EmergencyRepository _repository;
  late final GetEmergencyReports _getReports;
  late final UpdateEmergencyStatus _updateStatus;

  List<EmergencyReport> _reports = const [];
  String? _selectedId;
  bool _loading = true;
  String? _error;
  bool _processing = false;

  String get _role => widget.user['role']?.toString() ?? 'WARGA';

  bool get _canManage => _role == 'KETUA_RT' || _role == 'PETUGAS_KEAMANAN';

  bool get _isCoordinator => _role == 'KOORDINATOR';

  EmergencyReport? get _selected {
    for (final report in _reports) {
      if (report.id == _selectedId) return report;
    }
    return widget.initialReport;
  }

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        EmergencyRepositoryImpl(
          EmergencyRemoteDataSource(DioClient.create()),
        );
    _getReports = GetEmergencyReports(_repository);
    _updateStatus = UpdateEmergencyStatus(_repository);
    _selectedId = widget.initialReport?.id;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final reports = await _getReports();

      if (!mounted) return;

      setState(() {
        _reports = reports;
        _loading = false;

        final selectedExists =
            reports.any((report) => report.id == _selectedId);

        if (!selectedExists) {
          EmergencyReport? preferred;
          for (final report in reports) {
            if (!report.isDone) {
              preferred = report;
              break;
            }
          }
          _selectedId =
              (preferred ?? (reports.isEmpty ? null : reports.first))?.id;
        }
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
            'Periksa jaringan lalu coba lagi.';
      }
    }

    final message = error.toString().replaceFirst('Exception: ', '').trim();

    if (message.isNotEmpty && message != 'Exception') {
      return message;
    }

    return 'Status laporan belum dapat dimuat. Silakan coba lagi.';
  }

  String _formatDateTime(DateTime? date) {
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

    String two(int value) => value.toString().padLeft(2, '0');

    return '${date.day} ${months[date.month - 1]} ${date.year}, '
        '${two(date.hour)}:${two(date.minute)}';
  }

  Future<void> _changeStatus(EmergencyReport report) async {
    final nextStatus = report.nextStatus;
    if (nextStatus == null || _processing) return;

    final label = nextStatus == 'DIPROSES'
        ? 'menandai laporan sebagai Sedang Diproses'
        : 'menandai laporan sebagai Selesai';

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: _red,
            size: 40,
          ),
          title: Text(
            'Ubah status laporan?',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Yakin ingin $label untuk laporan kategori '
            '"${report.kategori}"?',
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.5,
              color: _muted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _greenDark),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ya, Teruskan'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _processing = true;
    });

    try {
      await _updateStatus(report.id, nextStatus);

      if (!mounted) return;

      setState(() {
        _processing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status laporan berhasil diperbarui.'),
          backgroundColor: _greenDark,
          behavior: SnackBarBehavior.floating,
        ),
      );

      await _load();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _processing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_errorMessage(error)),
          backgroundColor: _red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: _text,
      ),
    );
  }

  Widget _timelineStep({
    required String title,
    required String timeLabel,
    required bool completed,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                Container(
                  width: 17,
                  height: 17,
                  decoration: BoxDecoration(
                    color: completed ? _green : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: completed ? _green : const Color(0xFFD6E0D9),
                      width: 2,
                    ),
                  ),
                  child: completed
                      ? const Icon(
                          Icons.check,
                          size: 11,
                          color: Colors.white,
                        )
                      : null,
                ),
                if (!isLast)
                  const Expanded(
                    child: SizedBox(
                      width: 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: Color(0xFFDCE9E0)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeLabel,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: _muted,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _text,
            ),
          ),
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'MENUNGGU':
        return const Color(0xFFB7791F);
      case 'DIPROSES':
        return _green;
      case 'SELESAI':
        return const Color(0xFF3B5BA9);
      default:
        return _muted;
    }
  }

  Widget _reportTile(EmergencyReport report) {
    final selected = report.id == _selected?.id;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: _processing ? null : () => setState(() => _selectedId = report.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _green : _border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.kategori,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatDateTime(report.createdAt),
                    style: GoogleFonts.inter(fontSize: 10, color: _muted),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: _statusColor(report.status).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                report.statusLabel.isEmpty ? report.status : report.statusLabel,
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: _statusColor(report.status),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF084C27)),
            ),
          ),
        ],
      );
    }

    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 24, 17, 28),
        children: [
          _sectionCard(
            child: Column(
              children: [
                const Icon(Icons.error_outline_rounded, color: _red, size: 36),
                const SizedBox(height: 10),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    height: 1.5,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Coba Lagi'),
                  style: FilledButton.styleFrom(backgroundColor: _greenDark),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final selected = _selected;

    if (selected == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 24, 17, 28),
        children: [
          _sectionCard(
            child: Column(
              children: [
                const Icon(
                  Icons.inbox_rounded,
                  color: _muted,
                  size: 36,
                ),
                const SizedBox(height: 10),
                Text(
                  _canManage || _isCoordinator
                      ? 'Belum ada laporan SOS masuk.'
                      : 'Belum ada laporan SOS yang kamu kirim.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    height: 1.5,
                    color: _text,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final isWaiting = selected.isWaiting;
    final reachedProcessed = selected.isProcessed || selected.isDone;

    return ListView(
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _greenDark,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: Color(0xFF9BE7B5),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'STATUS LAPORAN SOS',
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: const Color(0xFFB9F2CC),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                selected.statusLabel.isEmpty
                    ? selected.status
                    : selected.statusLabel.toUpperCase(),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Laporan tersimpan di server. Status berubah ketika '
                'Ketua RT atau Petugas Keamanan memperbaruinya pada '
                'dashboard petugas. Aplikasi belum mengirim push '
                'notification, WhatsApp, atau SMS otomatis.',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  height: 1.5,
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Linimasa Laporan'),
              const SizedBox(height: 14),
              _timelineStep(
                title: 'Laporan dibuat',
                timeLabel: _formatDateTime(selected.createdAt),
                completed: true,
                isLast: false,
              ),
              _timelineStep(
                title: 'Sedang diproses',
                timeLabel: reachedProcessed
                    ? 'Diperbarui ${_formatDateTime(selected.updatedAt)}'
                    : 'Belum diproses petugas',
                completed: reachedProcessed,
                isLast: false,
              ),
              _timelineStep(
                title: 'Selesai',
                timeLabel: selected.isDone
                    ? 'Diperbarui ${_formatDateTime(selected.updatedAt)}'
                    : 'Belum selesai',
                completed: selected.isDone,
                isLast: true,
              ),
              const Divider(height: 8),
              _detailRow('Kategori', selected.kategori),
              const SizedBox(height: 8),
              _detailRow(
                'Koordinat',
                '${selected.latitude.toStringAsFixed(5)}, '
                    '${selected.longitude.toStringAsFixed(5)}',
              ),
              if (selected.namaPelapor != null) ...[
                const SizedBox(height: 8),
                _detailRow('Pelapor', selected.namaPelapor!),
              ],
              if (selected.blokRumah != null || selected.noRumah != null) ...[
                const SizedBox(height: 8),
                _detailRow(
                  'Rumah',
                  'Blok ${selected.blokRumah ?? '-'} '
                      'No. ${selected.noRumah ?? '-'}',
                ),
              ],
              const SizedBox(height: 8),
              _detailRow(
                  'Terakhir diubah', _formatDateTime(selected.updatedAt)),
            ],
          ),
        ),
        if (_canManage && selected.nextStatus != null) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _processing ? null : () => _changeStatus(selected),
              icon: _processing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.update_rounded, size: 17),
              label: Text(
                selected.nextStatus == 'DIPROSES'
                    ? 'Tandai Sedang Diproses'
                    : 'Tandai Selesai',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _greenDark,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
        ],
        if (_isCoordinator) ...[
          const SizedBox(height: 14),
          _sectionCard(
            child: Row(
              children: [
                const Icon(Icons.visibility_rounded, color: _muted, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Peran Koordinator hanya memantau laporan. '
                    'Perubahan status dilakukan Ketua RT atau '
                    'Petugas Keamanan.',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      height: 1.5,
                      color: _muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (isWaiting && !_canManage && !_isCoordinator) ...[
          const SizedBox(height: 14),
          _sectionCard(
            child: Row(
              children: [
                const Icon(Icons.hourglass_top_rounded,
                    color: _muted, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Laporan sedang menunggu diproses petugas. '
                    'Tarik untuk memuat ulang status.',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      height: 1.5,
                      color: _muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_reports.length > 1) ...[
          const SizedBox(height: 20),
          _sectionTitle('Laporan Lainnya'),
          const SizedBox(height: 10),
          for (final report in _reports)
            if (report.id != selected.id) _reportTile(report),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: _greenDark),
        ),
        title: Text(
          'Status Laporan SOS',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _greenDark,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loading || _processing ? null : _load,
            icon: const Icon(Icons.refresh_rounded, color: _greenDark),
            tooltip: 'Muat ulang status',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _greenDark,
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }
}
