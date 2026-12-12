import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/entities/attendance_record.dart';
import '../../domain/repositories/attendance_repository.dart';

class AttendanceSuccessPage extends StatelessWidget {
  const AttendanceSuccessPage({
    super.key,
    required this.attendance,
    this.user = const {},
    this.repository,
  });

  final AttendanceRecord attendance;
  final Map<String, dynamic> user;
  final AttendanceRepository? repository;

  static const Color _greenDark = Color(0xFF084C27);
  static const Color _green = Color(0xFF107C41);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _border = Color(0xFFDFEEE4);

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
        '${two(date.hour)}:${two(date.minute)}:${two(date.second)} WIB';
  }

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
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
          'Absensi Tercatat',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _greenDark,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 20, 17, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8FFF0),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: _green,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Absensi berhasil dicatat',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Waktu absensi di bawah berasal dari server, '
                  'bukan jam perangkat.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    height: 1.5,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 18),
                _detailRow(
                  'Kegiatan',
                  attendance.eventJudul ?? 'Kegiatan',
                ),
                const SizedBox(height: 9),
                _detailRow(
                  'Waktu absensi',
                  _formatDateTime(attendance.waktuAbsen),
                ),
                const SizedBox(height: 9),
                _detailRow(
                  'Koordinat',
                  '${attendance.latitude.toStringAsFixed(6)}, '
                      '${attendance.longitude.toStringAsFixed(6)}',
                ),
                if (attendance.distanceMeters != null) ...[
                  const SizedBox(height: 9),
                  _detailRow(
                    'Jarak dari titik',
                    '${attendance.distanceMeters} meter',
                  ),
                ],
                if (attendance.isMocked) ...[
                  const SizedBox(height: 9),
                  _detailRow('Mock GPS', 'Terdeteksi perangkat (dicatat)'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Selesai'),
              style: FilledButton.styleFrom(
                backgroundColor: _greenDark,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
