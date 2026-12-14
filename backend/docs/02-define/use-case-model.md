# Model Use Case SapuLidi

Dokumen ini memuat aktor, daftar use case, dan skenario rinci yang dapat langsung dipakai
untuk menggambar **diagram use case** pada laporan. Sumber kebenaran: route dan policy pada
`backend/src/`, kontrak `backend/openapi/openapi.yaml`, serta halaman pada `frontend/lib/features/`.

## 1. Aktor

| Aktor | Peran pada `User.role` | Kewenangan yang benar-benar ditegakkan | Bukti |
|---|---|---|---|
| Warga | `WARGA` | Mengajukan pembayaran, surat, peminjaman, absensi, kontribusi Rewards, aspirasi, laporan tamu, SOS; melihat data miliknya | `backend/src/policies/*.policy.js` |
| Ketua RT | `KETUA_RT` | Verifikasi pembayaran, status surat, status peminjaman, status aspirasi, verifikasi kontribusi Rewards, ringkasan komunitas, kelola berita | `finance.policy.js`, `letter.policy.js`, `loan.policy.js`, `aspiration.policy.js`, `rewards.policy.js`, `news.policy.js` |
| Koordinator | `KOORDINATOR` | Verifikasi pembayaran, proses peminjaman, kelola berita, melihat seluruh surat/absensi/SOS | policy pada modul terkait |
| Petugas Keamanan | `PETUGAS_KEAMANAN` | Menangani status laporan SOS, melihat seluruh absensi dan fotonya | `emergency.policy.js`, `attendance.policy.js` |
| Bendahara | `BENDAHARA` | Terdaftar pada enum `Role`, tetapi **belum memiliki kewenangan khusus** pada policy mana pun | `backend/src/policies/finance.policy.js` (komentar) |
| Layanan Email (Brevo SMTP) | — | Aktor pendukung: mengirim kode OTP registrasi dan reset password | `backend/src/providers/email_otp.provider.js` |

Catatan untuk gambar: **Bendahara sebaiknya tidak digambarkan** sebagai aktor dengan use case
sendiri, karena kewenangannya belum dibedakan dari pengurus lain. Jika tetap ingin
ditampilkan, beri keterangan "belum memiliki kewenangan khusus".

## 2. Daftar use case

Status: **T** = terimplementasi dan teruji, **S** = sebagian/informatif, **B** = belum tersedia.

| ID | Use case | Aktor utama | Endpoint / bukti | Status |
|---|---|---|---|---|
| UC-01 | Registrasi akun + verifikasi OTP email | Warga, Layanan Email | `POST /auth/register`, `/auth/otp/request`, `/auth/otp/verify` | T |
| UC-02 | Login nomor HP + password | Semua aktor | `POST /auth/login` | T |
| UC-03 | Lupa/reset password lewat OTP | Warga, Layanan Email | `POST /auth/otp/request`, `/auth/password/reset` | T |
| UC-04 | Lihat & ubah profil sendiri | Semua aktor | `GET/PATCH /auth/me` | T |
| UC-05 | Logout / hapus sesi lokal | Semua aktor | Klien menghapus Secure Storage | T |
| UC-06 | Lihat kas RT, tagihan, dan riwayat | Semua aktor | `GET /finance/summary`, `/finance/contacts` | T |
| UC-07 | Unggah bukti pembayaran | Warga | `POST /finance/payments` | T |
| UC-08 | Verifikasi / tolak pembayaran | Ketua RT, Koordinator | `GET /finance/payments/pending`, `PATCH /finance/payments/{id}/verify` | T |
| UC-09 | Unduh laporan kas PDF | Semua aktor | `GET /finance/cash-report.pdf` | T |
| UC-10 | Ajukan surat | Warga | `POST /letters` | T |
| UC-11 | Lihat riwayat & detail surat | Warga (milik), pengurus (semua) | `GET /letters`, `/letters/{id}` | T |
| UC-12 | Proses status & terbitkan surat PDF+QR | Ketua RT | `PATCH /letters/{id}/status` | T |
| UC-13 | Unduh PDF surat / bukti pengajuan | Pemilik, pengurus | `/letters/{id}/pdf`, `/letters/{id}/receipt.pdf` | T |
| UC-14 | Verifikasi surat lewat token QR | Semua aktor | `GET /letters/verify/{token}` | T |
| UC-15 | Lapor kunjungan tamu | Warga | `POST /guests` | T |
| UC-16 | Tandai tamu selesai | Pemilik/pengurus | `PATCH /guests/{id}/checkout` | T |
| UC-17 | Lihat katalog & detail aset | Semua aktor | `GET /inventory/assets`, `/inventory/assets/{id}` | T |
| UC-18 | Ajukan peminjaman aset | Warga | `POST /loans` | T |
| UC-19 | Proses peminjaman & pengembalian | Ketua RT | `PATCH /loans/{id}/status` | T |
| UC-20 | Lihat agenda kegiatan | Semua aktor | `GET /events` | T |
| UC-21 | Absensi selfie + GPS | Warga | `POST /attendances` | T |
| UC-22 | Lihat riwayat absensi | Sesuai peran | `GET /attendances` | T |
| UC-23 | Lihat foto selfie absensi | Pemilik, Ketua RT, Koordinator, Petugas | `GET /attendances/{id}/photo` | T |
| UC-24 | Lihat poin, badge, dan riwayat sendiri | Semua aktor | `GET /rewards/me` | T |
| UC-25 | Ajukan kontribusi kerja bakti | Warga | `POST /rewards/contributions` | T |
| UC-26 | Verifikasi / tolak kontribusi | Ketua RT | `GET /rewards/pending`, `PATCH /rewards/contributions/{id}/verify` | T |
| UC-27 | Lihat ringkasan komunitas | Ketua RT | `GET /rewards/public` | T |
| UC-28 | Lihat katalog hadiah | Semua aktor | Halaman `rewards_page.dart` (tanpa endpoint penukaran) | S |
| UC-29 | Baca berita dan warta terkini media | Semua aktor | `GET /news`, `/news/{id}`, `/news/external` | T |
| UC-30 | Kelola & terbitkan berita | Ketua RT, Koordinator | `POST/PUT/PATCH/DELETE /news` | T |
| UC-31 | Lihat notifikasi & tandai dibaca | Semua aktor | `GET /notifications`, `PATCH /notifications/{id}/read` | T |
| UC-32 | Kirim laporan SOS | Warga | `POST /emergencies` (rate limit 5/menit/IP) | T |
| UC-33 | Tangani status laporan SOS | Ketua RT, Petugas Keamanan | `PATCH /emergencies/{id}/status` | T |
| UC-34 | Lihat kontak darurat | Semua aktor | `GET /emergencies/contacts` | T |
| UC-35 | Ajukan aspirasi | Warga | `POST /aspirations` | T |
| UC-36 | Dukung & komentari aspirasi | Semua aktor | `POST/DELETE /aspirations/{id}/support`, `POST /aspirations/{id}/comments` | T |
| UC-37 | Ubah status aspirasi + tanggapan | Ketua RT | `PATCH /aspirations/{id}/status` | T |
| UC-38 | Lihat riwayat status aspirasi | Semua aktor | `GET /aspirations/{id}/history` | T |
| UC-39 | Baca panduan warga | Semua aktor | Halaman `panduan_warga_page.dart` | T |
| — | Kelola kegiatan (buat/ubah Event) | Pengurus | Belum ada UI/API tulis | B |
| — | Penukaran hadiah / voucher mitra | Warga | Belum ada transaksi penukaran | B |
| — | Modul admin | Admin | Belum ada UI/API | B |

## 3. Sumber diagram

Dua berkas PlantUML siap render (tanpa perlu menggambar manual):

| Berkas | Isi | Saran pemakaian |
|---|---|---|
| `backend/docs/02-define/diagrams/use-case-sapulidi.puml` | Seluruh 39 use case, 5 aktor, dikelompokkan per modul | Lampiran atau gambar detail |
| `backend/docs/02-define/diagrams/use-case-inti.puml` | Hanya alur inti Rewards & kerja bakti | **Gambar utama pada naskah** |

Cara membuat gambar:

1. Buka <https://www.plantuml.com/plantuml/uml/>, tempel isi berkas `.puml`, lalu unduh
   **PNG** atau **SVG**.
2. Atau pasang ekstensi *PlantUML* di VS Code, buka berkas, tekan `Alt+D` untuk pratinjau.
3. Simpan hasil ke `backend/docs/presentation/slides/` dengan nama `use-case-inti.png`.

Pemeriksaan cepat: setiap use case pada gambar harus memiliki aktor yang benar sesuai tabel
Bagian 1, dan tidak boleh ada garis dari Warga ke use case verifikasi.

## 4. Skenario rinci use case inti

### UC-21 Absensi selfie + GPS

| Bagian | Isi |
|---|---|
| Aktor | Warga |
| Prasyarat | Sudah login; kegiatan ada pada jendela waktu absensi; izin kamera dan lokasi aktif |
| Pemicu | Warga menekan tombol absen pada halaman agenda |
| Alur utama | (1) Klien mengambil selfie dan koordinat GPS. (2) Klien mengirim multipart ke `POST /attendances`. (3) Server memvalidasi jendela waktu, radius 100 m, dan belum ada absensi pada kegiatan yang sama. (4) Server menyimpan `Attendance`. (5) Jika Event `rewardsEligible`, server membuat `RewardContribution` berstatus `PENDING`. (6) Server mengembalikan 201 beserta status absensi. |
| Alur alternatif | Di luar radius → 403 dan foto yang sudah diunggah dihapus. Di luar jendela waktu → ditolak. Sudah absen → ditolak tanpa duplikasi. GPS mock → dicatat pada `isMocked` dan **tidak** otomatis ditolak. |
| Pasca kondisi | Satu baris `Attendance`; paling banyak satu `RewardContribution` PENDING per absensi |
| Bukti | `backend/src/services/attendance.service.js`, `backend/src/utils/geo_helper.js` |

### UC-25 Ajukan kontribusi kerja bakti

| Bagian | Isi |
|---|---|
| Aktor | Warga |
| Prasyarat | Memiliki `Attendance` pada Event dengan `rewardsEligible = true`; belum ada kontribusi untuk absensi tersebut |
| Alur utama | (1) Klien mengirim `attendanceId` ke `POST /rewards/contributions`. (2) Server memastikan absensi milik warga tersebut. (3) Server memastikan Event layak Rewards. (4) Server menyisipkan `RewardContribution` berstatus `PENDING`. (5) Respons 201 berisi status pengajuan. |
| Alur alternatif | Kontribusi untuk absensi yang sama sudah ada → permintaan idempotent mengembalikan data yang sama (tidak menggandakan). Event tidak layak → ditolak. |
| Pasca kondisi | Pengajuan PENDING muncul pada antrean Ketua RT; poin **belum** bertambah |
| Bukti | `backend/src/services/reward.service.js`, `backend/src/repositories/reward.repository.js` |

### UC-26 Verifikasi / tolak kontribusi

| Bagian | Isi |
|---|---|
| Aktor | Ketua RT |
| Prasyarat | Terdapat pengajuan `PENDING`; pemanggil berperan `KETUA_RT` |
| Alur utama | (1) Ketua RT membuka antrean `GET /rewards/pending`. (2) Memutuskan `VERIFIED`. (3) Server memulai transaksi. (4) Status kontribusi diperbarui bersama `verifiedBy` dan `verifiedAt`. (5) Server menulis satu baris `RewardPointLedger` (`EARNED`, 2 poin). (6) Server menghitung jumlah kegiatan terverifikasi dan streak, lalu memberikan badge yang memenuhi syarat satu kali per warga. (7) Transaksi di-commit. |
| Alur alternatif | Keputusan `REJECTED` wajib menyertakan alasan dan **tidak** menulis ledger. Keputusan kedua atas pengajuan yang sama → 409. Pemanggil bukan Ketua RT → 403. |
| Pasca kondisi | Poin bertambah tepat 2; ledger append-only bertambah satu baris; badge dapat bertambah |
| Bukti | `backend/src/services/reward.service.js`, `backend/src/constants/rewards.js` |

Catatan tata kelola yang harus ditulis sebagai keterbatasan: **kontribusi Ketua RT sendiri
belum memiliki verifikator**. Mekanisme verifikasi oleh Koordinator atau pengurus lain belum
ditetapkan, sehingga pada MVP hal tersebut belum diimplementasikan.

## 5. Checklist gambar use case

- [ ] Aktor digambar di luar batas sistem; sistem digambar sebagai kotak berlabel "SapuLidi".
- [ ] Hanya use case inti yang dimasukkan; detail teknis (endpoint) tidak ditulis di gambar.
- [ ] Relasi `<<include>>` dipakai hemat, hanya untuk ketergantungan yang benar-benar wajib
      (mis. absensi → pengajuan kontribusi).
- [ ] Tidak ada panah dari Warga ke use case verifikasi.
- [ ] Keterangan gambar menyebut sumber: "diadaptasi dari implementasi pada repository".
- [ ] Gambar inti memakai `use-case-inti.puml`, bukan versi 39 use case.
