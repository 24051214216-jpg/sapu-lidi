import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Panduan singkat penggunaan layanan SapuLidi bagi warga.
class PanduanWargaPage extends StatelessWidget {
  const PanduanWargaPage({super.key});

  static const Color _green = Color(0xFF006130);
  static const Color _background = Color(0xFFFAF8FF);
  static const Color _text = Color(0xFF131B2E);
  static const Color _muted = Color(0xFF667085);
  static const Color _line = Color(0xFFE7EAF2);
  static const Color _softGreen = Color(0xFFE8F8ED);

  static const List<({IconData icon, String title, List<String> points})>
      _sections = [
    (
      icon: Icons.person_outline_rounded,
      title: 'Mulai & Akun',
      points: [
        'Login menggunakan nomor HP dan password. OTP email hanya digunakan untuk registrasi dan lupa password.',
        'Sesi tersimpan di perangkat, sehingga aplikasi dapat langsung membuka dashboard setelah ditutup dan dibuka kembali.',
        'Gunakan menu Keluar dari header atau profil untuk mengakhiri sesi pada perangkat bersama.',
      ],
    ),
    (
      icon: Icons.account_balance_wallet_outlined,
      title: 'Keuangan & Iuran',
      points: [
        'Periksa tagihan aktif, saldo kas, dan riwayat pembayaran pada tab Keuangan.',
        'QRIS pada detail tagihan adalah simulasi DEMO dan tidak dapat digunakan untuk transaksi nyata.',
        'Untuk alur aplikasi, transfer secara manual lalu gunakan Upload Bukti Transfer. Pembayaran diteruskan ke verifikasi pengurus; tagihan menjadi LUNAS dan saldo kas bertambah setelah pembayaran diterima.',
        'Rekening kas yang berlabel Demo adalah akun simulasi. Pada lingkungan nyata, informasi rekening mengikuti konfigurasi resmi RT/RW.',
      ],
    ),
    (
      icon: Icons.event_available_outlined,
      title: 'Agenda, Absensi & Rewards',
      points: [
        'Kegiatan kerja bakti yang ditandai layak Rewards memiliki penanda khusus pada detail agenda.',
        'Absen melalui kamera dan GPS selama kegiatan berlangsung dan berada dalam radius kegiatan.',
        'Absensi pada kegiatan layak membuat pengajuan kontribusi berstatus menunggu. Poin baru diberikan setelah Ketua RT memverifikasi kontribusi fisik.',
        'Satu kegiatan layak terverifikasi bernilai 2 poin. Badge diberikan pada 5, 10, dan 20 kegiatan terverifikasi, serta Warga Konsisten untuk 3 kegiatan layak berturut-turut.',
        'Lihat poin, badge, riwayat, dan ledger melalui Profil → Rewards & Badges.',
      ],
    ),
    (
      icon: Icons.handyman_outlined,
      title: 'Surat, Pinjam Alat & Buku Tamu',
      points: [
        'E-Surat: ajukan keperluan dengan jelas. Ketua RT memproses status; PDF resmi dan QR Code tersedia setelah surat selesai dan verifikasi QR memerlukan login.',
        'Pinjam Alat: pengajuan berstatus DIAJUKAN, diproses Ketua RT, dan dapat ditandai kembali setelah selesai. Durasi peminjaman mengikuti ketentuan pada formulir.',
        'Buku Tamu: laporkan tamu yang menginap lebih dari 1×24 jam. NIK tamu ditampilkan tersamarkan.',
      ],
    ),
    (
      icon: Icons.campaign_outlined,
      title: 'Berita, Aspirasi & Notifikasi',
      points: [
        'Kabar dari warga menunggu verifikasi pengurus sebelum terbit, sedangkan pengurus dapat menerbitkan kabar secara langsung.',
        'Aspirasi dapat didukung dan dikomentari warga. Perubahan status dilakukan Ketua RT dengan tanggapan/alasan.',
        'Notifikasi bersifat per akun. Periksa lonceng pada Beranda untuk pengingat iuran, kegiatan, dan pembaruan layanan.',
      ],
    ),
    (
      icon: Icons.sos_outlined,
      title: 'SOS & Keamanan',
      points: [
        'Fitur SOS di SapuLidi saat ini mencatat laporan ke server untuk dipantau pengurus/petugas melalui aplikasi.',
        'SOS belum memiliki push notification, WhatsApp, SMS, atau integrasi layanan darurat eksternal, sehingga laporan melalui aplikasi bukan jaminan petugas sudah menerima bantuan secara real-time.',
        'Untuk keadaan darurat yang mengancam keselamatan, segera hubungi kontak darurat setempat atau layanan darurat yang berlaku di wilayah Anda.',
      ],
    ),
    (
      icon: Icons.help_outline_rounded,
      title: 'Butuh Bantuan?',
      points: [
        'Untuk kendala iuran, hubungi Pengurus Keuangan melalui tombol kontak pada halaman Keuangan.',
        'Untuk kendala akun, gunakan Lupa Password melalui OTP email atau hubungi Ketua RT/pengurus.',
        'Apabila data tidak termuat, periksa koneksi lalu tarik untuk memuat ulang atau coba lagi beberapa saat.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: Text(
          'Panduan Warga',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(13, 14, 13, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF006130), Color(0xFF107C41)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamat datang di SapuLidi',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Panduan singkat untuk menggunakan layanan warga, '
                  'dari iuran dan kegiatan sampai Rewards gotong royong.',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    height: 1.5,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final section in _sections) ...[
            _sectionCard(section),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _sectionCard(
    ({IconData icon, String title, List<String> points}) section,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: _softGreen,
                  shape: BoxShape.circle,
                ),
                child: Icon(section.icon, size: 19, color: _green),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  section.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final point in section.points)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '• ',
                    style:
                        TextStyle(color: _green, fontWeight: FontWeight.w800),
                  ),
                  Expanded(
                    child: Text(
                      point,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.55,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
