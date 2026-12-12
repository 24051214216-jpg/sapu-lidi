import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/attendance_remote_datasource.dart';
import '../../data/repositories/attendance_repository_impl.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../../domain/usecases/get_attendance_history.dart';

class AttendanceHistoryPage extends StatefulWidget {
  const AttendanceHistoryPage({
    super.key,
    this.user = const {},
    this.repository,
    this.eventId,
    this.eventTitle,
  });

  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final AttendanceRepository? repository;

  /// Bila diisi, riwayat dibatasi pada kegiatan tersebut.
  final String? eventId;
  final String? eventTitle;

  @override
  State<AttendanceHistoryPage> createState() => _AttendanceHistoryPageState();
}

class _AttendanceHistoryPageState extends State<AttendanceHistoryPage> {
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _green = Color(0xFF107C41);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _border = Color(0xFFDFEEE4);
  static const Color _red = Color(0xFFC62828);

  late final AttendanceRepository _repository;
  late final GetAttendanceHistory _getHistory;

  List<AttendanceRecord> _attendances = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        AttendanceRepositoryImpl(
          AttendanceRemoteDataSource(DioClient.create()),
        );
    _getHistory = GetAttendanceHistory(_repository);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final attendances = await _getHistory(eventId: widget.eventId);

      if (!mounted) return;

      setState(() {
        _attendances = attendances;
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

    return 'Riwayat absensi belum dapat dimuat. Silakan coba lagi.';
  }

  String _formatDateTime(DateTime date) {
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

  Future<void> _showPhoto(AttendanceRecord attendance) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Foto Selfie Absensi',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: FutureBuilder<Uint8List>(
            future: _repository.getAttendancePhoto(attendance.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 180,
                  child: Center(
                    child: CircularProgressIndicator(color: _greenDark),
                  ),
                );
              }

              if (snapshot.hasError || !snapshot.hasData) {
                return Text(
                  'Foto belum dapat dimuat. '
                  'Periksa jaringan lalu coba lagi.',
                  style: GoogleFonts.inter(fontSize: 12, height: 1.5),
                );
              }

              return ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  snapshot.data!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('Foto tidak valid.'),
                    );
                  },
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  Widget _attendanceCard(AttendanceRecord attendance) {
    final subtitleParts = <String>[
      _formatDateTime(attendance.waktuAbsen),
      if (attendance.namaPeserta != null) attendance.namaPeserta!,
      if (attendance.blokRumah != null)
        'Blok ${attendance.blokRumah} No. ${attendance.noRumah ?? '-'}',
    ];

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _showPhoto(attendance),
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
                color: _green.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.fact_check_rounded,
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
                    attendance.eventJudul ?? 'Kegiatan',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitleParts.join(' • '),
                    style: GoogleFonts.inter(fontSize: 10, color: _muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${attendance.latitude.toStringAsFixed(5)}, '
                    '${attendance.longitude.toStringAsFixed(5)}',
                    style: GoogleFonts.inter(fontSize: 10, color: _muted),
                  ),
                  if (attendance.isMocked) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF2DB),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Peringatan: mock GPS',
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFB7791F),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.photo_library_rounded, color: _muted, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _messageCard({
    required IconData icon,
    required Color iconColor,
    required String message,
    required bool showRetry,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 36),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.5,
              color: _text,
            ),
          ),
          if (showRetry) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Coba Lagi'),
              style: FilledButton.styleFrom(backgroundColor: _greenDark),
            ),
          ],
        ],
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
          _messageCard(
            icon: Icons.error_outline_rounded,
            iconColor: _red,
            message: _error!,
            showRetry: true,
          ),
        ],
      );
    }

    if (_attendances.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 24, 17, 28),
        children: [
          _messageCard(
            icon: Icons.fact_check_outlined,
            iconColor: _muted,
            message: widget.eventId != null
                ? 'Belum ada absensi untuk kegiatan ini.'
                : 'Belum ada riwayat absensi.',
            showRetry: false,
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 28),
      children: [for (final a in _attendances) _attendanceCard(a)],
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
          widget.eventTitle != null
              ? 'Absensi: ${widget.eventTitle}'
              : 'Riwayat Absensi',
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
            tooltip: 'Muat ulang riwayat',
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
