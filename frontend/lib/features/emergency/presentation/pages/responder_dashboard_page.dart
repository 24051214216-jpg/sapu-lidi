import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/emergency_remote_datasource.dart';
import '../../data/repositories/emergency_repository_impl.dart';
import '../../domain/entities/emergency_report.dart';
import '../../domain/repositories/emergency_repository.dart';
import '../../domain/usecases/get_emergency_reports.dart';
import 'dispatch_status_page.dart';

/// Dashboard petugas untuk memantau seluruh laporan SOS masuk.
///
/// Ketua RT dan Petugas Keamanan juga dapat mengubah status dari
/// halaman detail. Koordinator hanya memantau.
class ResponderDashboardPage extends StatefulWidget {
  const ResponderDashboardPage({
    super.key,
    this.user = const {},
    this.repository,
  });

  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final EmergencyRepository? repository;

  @override
  State<ResponderDashboardPage> createState() => _ResponderDashboardPageState();
}

class _ResponderDashboardPageState extends State<ResponderDashboardPage> {
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _green = Color(0xFF107C41);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _red = Color(0xFFC62828);
  static const Color _border = Color(0xFFDFEEE4);

  static const List<String?> _filters = [
    null,
    'MENUNGGU',
    'DIPROSES',
    'SELESAI'
  ];

  static const List<String> _filterLabels = [
    'Semua',
    'Menunggu',
    'Diproses',
    'Selesai',
  ];

  late final EmergencyRepository _repository;
  late final GetEmergencyReports _getReports;

  List<EmergencyReport> _reports = const [];
  String? _selectedFilter;
  bool _loading = true;
  String? _error;

  String get _role => widget.user['role']?.toString() ?? 'WARGA';

  bool get _canManage => _role == 'KETUA_RT' || _role == 'PETUGAS_KEAMANAN';

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        EmergencyRepositoryImpl(
          EmergencyRemoteDataSource(DioClient.create()),
        );
    _getReports = GetEmergencyReports(_repository);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final reports = await _getReports(status: _selectedFilter);

      if (!mounted) return;

      setState(() {
        _reports = reports;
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
            'Periksa jaringan lalu coba lagi.';
      }
    }

    final message = error.toString().replaceFirst('Exception: ', '').trim();

    if (message.isNotEmpty && message != 'Exception') {
      return message;
    }

    return 'Laporan SOS belum dapat dimuat. Silakan coba lagi.';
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

  Future<void> _openDetail(EmergencyReport report) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DispatchStatusPage(
          user: widget.user,
          repository: _repository,
          initialReport: report,
        ),
      ),
    );

    if (mounted) {
      await _load();
    }
  }

  Widget _reportTile(EmergencyReport report) {
    final pelapor = [
      if (report.namaPelapor != null) report.namaPelapor!,
      if (report.blokRumah != null)
        'Blok ${report.blokRumah} No. ${report.noRumah ?? '-'}',
    ].join(' • ');

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _openDetail(report),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: _red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.sos_rounded,
                color: _red,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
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
                    '${_formatDateTime(report.createdAt)}'
                    '${pelapor.isEmpty ? '' : ' • $pelapor'}',
                    style: GoogleFonts.inter(fontSize: 10, color: _muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${report.latitude.toStringAsFixed(5)}, '
                    '${report.longitude.toStringAsFixed(5)}',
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
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: _muted, size: 18),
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: _border),
            ),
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

    if (_reports.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 24, 17, 28),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                const Icon(Icons.inbox_rounded, color: _muted, size: 36),
                const SizedBox(height: 10),
                Text(
                  _selectedFilter == null
                      ? 'Belum ada laporan SOS masuk.'
                      : 'Tidak ada laporan dengan status ini.',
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 28),
      children: [
        for (final report in _reports) _reportTile(report),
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
          'Dashboard Petugas SOS',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _greenDark,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded, color: _greenDark),
            tooltip: 'Muat ulang laporan',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(17, 10, 17, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _canManage
                      ? 'Ketuk laporan untuk mengubah statusnya.'
                      : 'Koordinator hanya memantau laporan masuk.',
                  style: GoogleFonts.inter(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < _filters.length; i++) ...[
                        ChoiceChip(
                          label: Text(_filterLabels[i]),
                          selected: _selectedFilter == _filters[i],
                          selectedColor: _greenDark,
                          labelStyle: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _selectedFilter == _filters[i]
                                ? Colors.white
                                : _text,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedFilter = _filters[i];
                            });
                            _load();
                          },
                        ),
                        if (i != _filters.length - 1) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: _greenDark,
              onRefresh: _load,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }
}
