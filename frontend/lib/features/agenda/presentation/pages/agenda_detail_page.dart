import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../attendance/presentation/pages/attendance_camera_page.dart';
import '../../../attendance/presentation/pages/attendance_history_page.dart';
import '../../domain/entities/agenda.dart';
import '../../domain/repositories/agenda_repository.dart';
import '../../domain/usecases/get_agenda_detail.dart';

class AgendaDetailPage extends StatefulWidget {
  const AgendaDetailPage({
    super.key,
    required this.event,
    this.repository,
    this.user = const {},
  });

  /// Kegiatan yang dipilih dari daftar.
  final AgendaEvent event;

  /// Bila diisi, detail dimuat ulang dari server berdasarkan id kegiatan.
  final AgendaRepository? repository;

  final Map<String, dynamic> user;

  @override
  State<AgendaDetailPage> createState() => _AgendaDetailPageState();
}

class _AgendaDetailPageState extends State<AgendaDetailPage> {
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _green = Color(0xFF107C41);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _border = Color(0xFFDFEEE4);

  late AgendaEvent _event;
  String? _refreshError;

  @override
  void initState() {
    super.initState();
    _event = widget.event;
    _refresh();
  }

  Future<void> _refresh() async {
    final repository = widget.repository;
    if (repository == null) return;

    try {
      final fresh = await GetAgendaDetail(repository).call(widget.event.id);

      if (!mounted) return;

      setState(() {
        _event = fresh;
        _refreshError = null;
      });
    } catch (error) {
      if (!mounted) return;

      // Data dari daftar tetap ditampilkan; kegagalan hanya dicatat.
      setState(() {
        _refreshError = 'Detail terbaru belum dapat dimuat. '
            'Informasi di bawah berasal dari daftar agenda.';
      });
    }
  }

  String _two(int value) => value.toString().padLeft(2, '0');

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
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu'
    ];

    return '${days[date.weekday - 1]}, ${date.day} '
        '${months[date.month - 1]} ${date.year} • '
        '${_two(date.hour)}:${_two(date.minute)} WIB';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'AKAN_DATANG':
        return const Color(0xFFB7791F);
      case 'BERLANGSUNG':
        return _green;
      case 'SELESAI':
        return const Color(0xFF3B5BA9);
      default:
        return _muted;
    }
  }

  String get _role => widget.user['role']?.toString() ?? 'WARGA';

  bool get _isStaffViewer =>
      ['KETUA_RT', 'KOORDINATOR', 'PETUGAS_KEAMANAN'].contains(_role);

  String get _attendanceNote {
    if (_event.isAttendanceOpen) {
      return 'Kegiatan sedang berlangsung dan titik lokasi tercatat. '
          'Ambil selfie dan lokasi GPS untuk mencatat absensi '
          '(validasi radius 100 meter di server).';
    }

    if (_event.isOngoing) {
      return 'Kegiatan sedang berlangsung, tetapi titik lokasi '
          'belum dicatat sehingga absensi tidak dapat dibuka.';
    }

    if (_event.isUpcoming) {
      return 'Absensi hanya dapat dilakukan saat kegiatan '
          'sedang berlangsung.';
    }

    return 'Kegiatan ini telah selesai.';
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

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _green),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _muted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  height: 1.45,
                  color: _text,
                ),
              ),
            ],
          ),
        ),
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
          'Detail Kegiatan',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _greenDark,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 16, 17, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _greenDark,
              borderRadius: BorderRadius.circular(19),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _event.statusLabel.isEmpty
                        ? _event.status
                        : _event.statusLabel,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFB9F2CC),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _event.judul,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  _event.lokasi,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          if (_refreshError != null) ...[
            const SizedBox(height: 12),
            _sectionCard(
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: _muted,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _refreshError!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.45,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow(
                  Icons.play_circle_outline_rounded,
                  'MULAI',
                  _formatDateTime(_event.mulaiAt),
                ),
                const SizedBox(height: 14),
                _detailRow(
                  Icons.stop_circle_outlined,
                  'SELESAI',
                  _formatDateTime(_event.selesaiAt),
                ),
                const SizedBox(height: 14),
                _detailRow(Icons.location_on_rounded, 'LOKASI', _event.lokasi),
                if (_event.hasLocation) ...[
                  const SizedBox(height: 14),
                  _detailRow(
                    Icons.my_location_rounded,
                    'KOORDINAT TITIK KEGIATAN',
                    '${_event.latitude!.toStringAsFixed(6)}, '
                        '${_event.longitude!.toStringAsFixed(6)}',
                  ),
                ] else ...[
                  const SizedBox(height: 14),
                  _detailRow(
                    Icons.location_off_rounded,
                    'KOORDINAT TITIK KEGIATAN',
                    'Belum dicatat',
                  ),
                ],
                if (_event.rewardsEligible) ...[
                  const SizedBox(height: 14),
                  _detailRow(
                    Icons.emoji_events_outlined,
                    'REWARDS',
                    'Layak poin — 2 poin setelah kontribusi fisik diverifikasi Ketua RT',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deskripsi Kegiatan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _event.deskripsi,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    height: 1.6,
                    color: _text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: _event.isAttendanceOpen
                  ? const Color(0xFFEAF7EE)
                  : const Color(0xFFFFF6E8),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: _event.isAttendanceOpen
                    ? const Color(0xFFBFE3CD)
                    : const Color(0xFFF2D9AC),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.fact_check_rounded,
                  size: 20,
                  color: _event.isAttendanceOpen
                      ? _green
                      : const Color(0xFFB7791F),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Absensi Kegiatan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: _text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _attendanceNote,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          height: 1.5,
                          color: _muted,
                        ),
                      ),
                      if (_event.isAttendanceOpen && _role == 'WARGA') ...[
                        const SizedBox(height: 11),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AttendanceCameraPage(
                                    event: _event,
                                    user: widget.user,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.photo_camera_front_rounded,
                              size: 17,
                            ),
                            label: const Text('Absen Sekarang'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _greenDark,
                              padding: const EdgeInsets.symmetric(
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (_isStaffViewer) ...[
                        const SizedBox(height: 11),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AttendanceHistoryPage(
                                    user: widget.user,
                                    eventId: _event.id,
                                    eventTitle: _event.judul,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.fact_check_outlined,
                              size: 17,
                            ),
                            label: const Text('Lihat Absensi Kegiatan'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _greenDark,
                              side: const BorderSide(color: _green),
                              padding: const EdgeInsets.symmetric(
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _statusColor(_event.status),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                'Status diturunkan dari jadwal kegiatan '
                '(${_event.statusLabel.isEmpty ? _event.status : _event.statusLabel}).',
                style: GoogleFonts.inter(fontSize: 10, color: _muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
