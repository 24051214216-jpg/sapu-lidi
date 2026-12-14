# Sapu Lidi

> Super-app layanan warga RT/RW: autentikasi warga, kas & iuran, e-surat, buku tamu,
> siaga darurat (SOS), inventaris alat, absensi kegiatan, warta warga, serta
> Community Rewards & Badges berbasis kontribusi kerja bakti terverifikasi.

| | |
|---|---|
| **Nama** | Naufal Daffa Wimasurya |
| **NIM** | 24051214216 |
| **Mata Kuliah** | Pemrograman Aplikasi Bergerak (Tugas Akhir, individu) |
| **Judul** | Sapu Lidi: Super-App Layanan Warga RT/RW Berbasis Flutter dan Node.js dengan Community Rewards & Badges |

## Status implementasi

Dokumen ini menggambarkan kondisi kode saat ini, bukan rencana.

| Bagian | Status |
|---|---|
| Autentikasi (registrasi, OTP email, login, reset password, profil) | Berjalan end-to-end |
| Dashboard profil warga (`GET /auth/me`, ubah nama `PATCH /auth/me`) | Berjalan |
| Keuangan (kas RT, tagihan, riwayat, unggah bukti, verifikasi pengurus, PDF kas) | Berjalan end-to-end |
| Buku tamu (lapor, daftar/riwayat, tandai selesai) | Berjalan end-to-end |
| E-Surat (ajukan, riwayat, status, PDF resmi + QR setelah disetujui, bukti pengajuan PDF) | Berjalan end-to-end |
| Sesi tersimpan (buka aplikasi langsung ke dashboard) | Berjalan |
| Platform Flutter Web & Android | Tersedia |
| Kontak darurat SOS dari data pengurus server | Berjalan |
| Aspirasi (pengajuan, dukungan, komentar, status oleh Ketua RT) | Berjalan end-to-end |
| Community Rewards MVP (poin gotong royong dari Attendance, ledger, badge; verifikasi Ketua RT) | Berjalan end-to-end |
| Test otomatis | 165 test Flutter dan 302 test Node.js (auth, keuangan, buku tamu, e-surat, agenda/absensi, aspirasi, Rewards) |

Rincian audit dan rencana ada di `AGENTS.md` (aturan kerja) dan riwayat commit.
Langkah demonstrasi aplikasi ada di `docs/04-deliver/demo-runbook.md`.

Dokumentasi teknis untuk laporan:

| Dokumen | Isi |
|---|---|
| `docs/03-develop/architecture/architecture-overview.md` | Arsitektur sistem, alur permintaan, keamanan, deployment, dan sumber diagram Mermaid |
| `docs/02-define/use-case-model.md` | Aktor, 39 use case, skenario rinci, dan berkas PlantUML |
| `database/erd/README.md` | Spesifikasi ERD, diagram Mermaid per modul, kardinalitas, dan checklist gambar |
| `database/erd/sapulidi.dbml` | Sumber DBML untuk membuat gambar ERD di dbdiagram.io |
| `database/docs/data-dictionary.md` | Kamus data seluruh tabel dan kolom |
| `database/docs/naming-convention.md` | Konvensi penamaan basis data |

## Struktur repository

```
sapu-lidi/
├── frontend/   Flutter (feature-first) — UI dan integrasi API
├── backend/    Node.js + Express (route > controller > service > repository)
├── database/   Skema aktual, seed demo, migrasi PostgreSQL
├── api/        Kontrak API (OpenAPI, contoh request/response)
├── docs/       Bahan desain dan dokumentasi
└── .github/    Workflow CI untuk backend dan frontend
```

Flutter tidak pernah berbicara langsung ke database. Alurnya selalu
Flutter (klien) → REST API Node.js → PostgreSQL.

## Prasyarat

- Flutter 3.x (stable) dengan Chrome untuk target web
- Node.js 24.x dan npm
- PostgreSQL 14+ (proyek ini diuji pada PostgreSQL 18)
- Android SDK **hanya** diperlukan bila ingin build APK

## Menjalankan backend

```powershell
cd backend
npm install
Copy-Item .env.example .env
# Isi DB_PASSWORD, JWT_SECRET, OTP_RESET_SECRET, OTP_HASH_SECRET,
# dan kredensial SMTP Brevo pada .env. Jangan commit file .env.
npm run dev
```

Health check: <http://localhost:3000/api/health>

Variabel wajib: `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`,
`JWT_SECRET`, `OTP_RESET_SECRET`, `OTP_HASH_SECRET` (tiga secret minimal 32 karakter).

## Menyiapkan database

Database kosong dapat dibangun dari repository:

```powershell
createdb -h localhost -U postgres sapulidi_db
psql -h localhost -U postgres -d sapulidi_db -v ON_ERROR_STOP=1 -f database/snapshots/schema.sql
psql -h localhost -U postgres -d sapulidi_db -v ON_ERROR_STOP=1 -f database/snapshots/seed-demo-data.sql
```

Penjelasan lengkap, peta tabel, dan nilai status ada di `database/README.md`.

Akun demo dari seed:

| Field | Nilai |
|---|---|
| Nomor HP | `081200000001` |
| Password | `DemoSapuLidi2026!` |

Akun demo hanya untuk pengembangan. Jangan dipakai di produksi.

### Aset dan data demo

`backend/storage/` di-ignore Git, sehingga berkas bukti transfer demo harus
disalin dari repository setelah database di-seed:

```powershell
cd backend
npm run setup:demo-assets          # salin aset ke backend/storage/payments/
npm run setup:demo-assets -- --check
```

Sebelum presentasi, geser jendela event absensi demo agar kegiatan tampak
sedang berlangsung. Skrip hanya mengubah `mulaiAt`/`selesaiAt` satu event dan
tidak menyentuh riwayat absensi:

```powershell
npm run demo:shift-event                                  # dry-run
npm run demo:shift-event -- --apply                       # konfirmasi interaktif
npm run demo:shift-event -- --start "2026-12-13T19:00:00+07:00" --duration-hours 3 --apply
```

Untuk memeriksa/menghapus sisa data uji berpenanda `(Uji E2E)`:

```powershell
npm run demo:cleanup-test-data          # dry-run
npm run demo:cleanup-test-data -- --apply
```

## Menjalankan frontend

```powershell
cd frontend
flutter pub get
flutter run -d chrome --web-port 5000
```

Default API: `http://localhost:3000/api/v1`. Ubah tanpa mengedit kode:

```powershell
flutter run -d chrome --web-port 5000 --dart-define=API_BASE_URL=http://localhost:3000/api/v1
```

Pastikan `CORS_ORIGIN` di `backend/.env` memuat alamat web yang dipakai,
misalnya `http://localhost:5000,http://127.0.0.1:5000`. Untuk emulator Android,
`localhost` mengarah ke emulator, bukan komputer; gunakan `10.0.2.2` sebagai host.

## Endpoint yang tersedia

Base URL: `/api/v1`.

| Method | Endpoint | Autentikasi | Keterangan |
|---|---|---|---|
| POST | `/auth/register` | - | Registrasi warga dan kirim OTP email |
| POST | `/auth/login` | - | Login nomor HP + password |
| POST | `/auth/otp/request` | - | Minta ulang OTP (registrasi/reset) |
| POST | `/auth/otp/verify` | - | Verifikasi OTP; registrasi mengembalikan sesi |
| POST | `/auth/password/reset` | - | Reset password dengan reset token |
| GET | `/auth/me` | Bearer | Profil warga yang sedang login |
| PATCH | `/auth/me` | Bearer | Mengubah nama tampilan profil |
| GET | `/finance/summary` | Bearer | Kas RT, tagihan, dan riwayat pembayaran |
| POST | `/finance/payments` | Bearer (WARGA) | Mengajukan pembayaran dengan bukti transfer (multipart) |
| GET | `/finance/payments/pending` | Bearer (KETUA_RT/KOORDINATOR) | Antrean verifikasi pembayaran |
| GET | `/finance/payments/{id}/proof` | Bearer | Berkas bukti transfer (pemilik/pengurus) |
| PATCH | `/finance/payments/{id}/verify` | Bearer (KETUA_RT/KOORDINATOR) | Menerima/menolak pembayaran |
| GET | `/finance/cash-report.pdf` | Bearer | PDF laporan kas dari data server |
| GET | `/finance/contacts` | Bearer | Kontak pengurus keuangan dari data pengguna |
| GET | `/guests` | Bearer | Daftar/riwayat laporan tamu sesuai peran |
| POST | `/guests` | Bearer | Warga melaporkan kunjungan tamu |
| PATCH | `/guests/{id}/checkout` | Bearer | Menandai tamu selesai menginap |
| GET | `/letters/types` | Bearer | Katalog jenis surat yang tersedia |
| GET | `/letters` | Bearer | Riwayat pengajuan surat sesuai peran |
| POST | `/letters` | Bearer (WARGA) | Mengajukan surat baru |
| GET | `/letters/{id}` | Bearer | Detail pengajuan surat |
| PATCH | `/letters/{id}/status` | Bearer (KETUA_RT) | Mengubah status pengajuan (SELESAI menerbitkan PDF+QR) |
| GET | `/letters/{id}/pdf` | Bearer | PDF surat resmi + QR (setelah disetujui) |
| GET | `/letters/{id}/receipt.pdf` | Bearer | PDF bukti pengajuan |
| GET | `/letters/verify/{token}` | Bearer | Verifikasi surat dari token QR |
| GET | `/inventory/assets` | Bearer | Katalog aset dan ketersediaan |
| GET | `/inventory/assets/{id}` | Bearer | Detail satu aset |
| GET | `/loans` | Bearer | Riwayat peminjaman sesuai peran |
| POST | `/loans` | Bearer (WARGA) | Mengajukan peminjaman aset |
| PATCH | `/loans/{id}/status` | Bearer (KETUA_RT) | Memproses persetujuan/pengembalian |
| GET | `/emergencies` | Bearer | Laporan SOS sesuai peran |
| GET | `/emergencies/contacts` | Bearer | Kontak darurat pengurus dari data server |
| POST | `/emergencies` | Bearer (WARGA) | Mengirim laporan SOS (rate limit 5/menit/IP) |
| PATCH | `/emergencies/{id}/status` | Bearer (KETUA_RT/PETUGAS_KEAMANAN) | Memproses/menyelesaikan laporan SOS |
| GET | `/events` | Bearer | Daftar kegiatan agenda (filter status/`attendanceOpen`) |
| GET | `/events/{id}` | Bearer | Detail satu kegiatan |
| GET | `/attendances` | Bearer | Riwayat absensi sesuai peran |
| POST | `/attendances` | Bearer (WARGA) | Absensi multipart (selfie + GPS, geofence 100 m) |
| GET | `/attendances/{id}/photo` | Bearer (pemilik/petugas) | Foto selfie absensi (privat, terautentikasi) |
| GET | `/news` | Bearer | Daftar berita (filter kategori/cakupan/pencarian/status untuk pengurus) |
| GET | `/news/external` | Bearer | Warta harian dari kanal RSS resmi media (cache `ExternalNews`) |
| GET | `/news/{id}` | Bearer | Detail berita |
| POST | `/news` | Bearer | Pengurus menerbitkan; warga mengajukan untuk verifikasi |
| PUT | `/news/{id}` | Bearer | Mengubah berita sesuai kewenangan |
| PATCH | `/news/{id}/status` | Bearer (KETUA_RT/KOORDINATOR) | Menerbitkan/menolak/menarik berita |
| DELETE | `/news/{id}` | Bearer | Mengarsipkan berita (soft-delete) sesuai kewenangan |
| GET | `/notifications` | Bearer | Notifikasi milik pengguna (`unreadCount` dari server) |
| GET | `/notifications/unread-count` | Bearer | Jumlah notifikasi belum dibaca |
| PATCH | `/notifications/read-all` | Bearer | Menandai semua notifikasi telah dibaca |
| PATCH | `/notifications/{id}/read` | Bearer | Menandai satu notifikasi telah dibaca |
| GET | `/aspirations` | Bearer | Daftar aspirasi + dukungan/komentar/status |
| POST | `/aspirations` | Bearer (WARGA) | Mengajukan aspirasi |
| GET | `/aspirations/{id}` | Bearer | Detail aspirasi + komentar |
| PUT/DELETE | `/aspirations/{id}` | Bearer | Mengubah/mengarsipkan sesuai kewenangan |
| POST/DELETE | `/aspirations/{id}/support` | Bearer | Dukung/batalkan dukungan (unik per warga) |
| POST | `/aspirations/{id}/comments` | Bearer | Menambah komentar |
| GET | `/aspirations/{id}/history` | Bearer | Riwayat perubahan status |
| PATCH | `/aspirations/{id}/status` | Bearer (KETUA_RT) | Mengubah status dengan tanggapan/alasan |
| GET | `/rewards/me` | Bearer | Ringkasan poin/badge, riwayat kontribusi, ledger milik sendiri |
| GET | `/rewards/public` | Bearer (KETUA_RT) | Ringkasan komunitas warga (nama, total poin, badge, kegiatan terverifikasi) |
| GET | `/rewards/pending` | Bearer (KETUA_RT) | Antrean verifikasi kontribusi Rewards |
| POST | `/rewards/contributions` | Bearer (WARGA) | Membuat pengajuan kontribusi idempotent dari Attendance |
| PATCH | `/rewards/contributions/{id}/verify` | Bearer (KETUA_RT) | Menerima (2 poin + ledger + badge) atau menolak beralasan |

Kontrak lengkap: `api/openapi/openapi.yaml`.

## Pengujian

```powershell
cd frontend
flutter analyze
flutter test

cd ../backend
npm test
npm run verify:demo   # dengan backend sudah berjalan
```

CI menjalankan keduanya pada setiap push/PR (`.github/workflows`).

## Keamanan

- `.env` di-ignore dan tidak boleh di-commit.
- Password memakai bcrypt (cost 12); OTP disimpan sebagai HMAC-SHA256.
- OTP memiliki masa berlaku, batas percobaan, dan status consumed.
- Semua query database memakai parameterized query.
- Jangan menyalin data warga nyata ke seed, fixture, atau log.

## Batasan yang diketahui

- Modul admin belum memiliki UI/API. Agenda masih read-only (belum ada
  endpoint kelola kegiatan); perubahan jadwal event demo dilakukan lewat
  skrip operasional, bukan dari aplikasi.
- Deteksi mock GPS di Flutter Web tidak dapat diandalkan; flag `isMocked`
  hanya dicatat dari perangkat dan tidak otomatis menolak absensi. Foto
  absensi disimpan pada private storage server (bukan di database) dan
  hanya disajikan melalui endpoint terautentikasi.
- SOS belum memiliki push notification, WhatsApp, atau SMS. Laporan yang
  tersimpan hanya tercatat di server dan dapat dipantau pada dashboard
  petugas; bukan layanan tanggap darurat real-time.
- E-Surat sudah menerbitkan PDF resmi dan QR Code setelah surat disetujui,
  tetapi belum memakai nomor surat resmi atau tanda tangan digital.
  Verifikasi token QR memerlukan login; belum ada endpoint verifikasi publik.
- Belum ada refresh token, endpoint logout server, atau mekanisme pencabutan token.
- Beberapa halaman masih menampilkan data simulasi lokal dan diberi label jelas.
- `docs/` dan `api/` sebagian masih berupa placeholder untuk modul yang belum dibuat.
