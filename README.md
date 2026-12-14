# Sapu Lidi — SuperApp Layanan Warga RT/RW

> SuperApp RT/RW berbasis Flutter dan Node.js untuk pelayanan warga, administrasi,
> keuangan, informasi lingkungan, kegiatan, inventaris, buku tamu, absensi, aspirasi,
> laporan darurat (SOS), warta harian media, serta Community Rewards & Badges berbasis
> kontribusi kerja bakti yang terverifikasi.

| Identitas | Keterangan |
|---|---|
| Nama | Naufal Daffa Wimasurya |
| NIM | 24051214216 |
| Mata kuliah | Pemrograman Aplikasi Bergerak (Tugas Akhir, individu) |
| Judul | Sapu Lidi: Super-App Layanan Warga RT/RW Berbasis Flutter dan Node.js dengan Community Rewards & Badges |

Dokumen ini menggambarkan kondisi kode saat ini, bukan rencana. Rincian status,
arsitektur, kontrak API, dan basis data berada pada dokumen pendukung yang ditautkan
di bagian [Dokumentasi](#dokumentasi).

## Daftar isi

- [Fitur dan status implementasi](#fitur-dan-status-implementasi)
- [Community Rewards & Badges](#community-rewards--badges)
- [Arsitektur](#arsitektur)
- [Struktur repository](#struktur-repository)
- [Prasyarat](#prasyarat)
- [Panduan menjalankan dari nol](#panduan-menjalankan-dari-nol)
- [Akun demo](#akun-demo)
- [Skrip operasional demo](#skrip-operasional-demo)
- [Kontrak API](#kontrak-api)
- [Basis data](#basis-data)
- [Pengujian](#pengujian)
- [Keamanan](#keamanan)
- [Batasan yang diketahui](#batasan-yang-diketahui)
- [Dokumentasi](#dokumentasi)

## Fitur dan status implementasi

| Modul | Fungsi utama | Status |
|---|---|---|
| Autentikasi | Register warga dengan OTP email, login nomor HP + password, lupa/reset password, sesi tersimpan | Berjalan end-to-end |
| Profil & dashboard | Profil warga terkini, ubah nama tampilan, ringkasan beranda | Berjalan |
| Agenda & absensi | Daftar kegiatan, absensi selfie + GPS dengan geofence, riwayat absensi sesuai peran | Berjalan (pengelolaan event masih read-only) |
| Community Rewards | Pengajuan kontribusi dari absensi, verifikasi Ketua RT, ledger poin, badge, katalog hadiah informatif | Berjalan end-to-end |
| Keuangan | Kas RT, tagihan iuran, riwayat pembayaran, unggah bukti transfer, verifikasi pengurus, PDF laporan kas | Berjalan end-to-end |
| E-Surat | Pengajuan surat, riwayat dan perubahan status, PDF resmi + QR setelah disetujui, PDF bukti pengajuan | Berjalan end-to-end |
| Buku tamu | Pelaporan kunjungan tamu, riwayat sesuai peran, tandai tamu selesai | Berjalan end-to-end |
| Inventaris & peminjaman | Katalog aset, pengajuan peminjaman, persetujuan/pengembalian oleh pengurus | Berjalan end-to-end |
| Berita RT | Berita/pengumuman warga dengan kategori, pengajuan warga, penerbitan oleh pengurus | Berjalan |
| Warta Terkini | Berita harian dari kanal RSS resmi media Indonesia (Antara, CNN Indonesia, Tempo), terpisah dari berita RT | Berjalan |
| Notifikasi | Notifikasi dalam aplikasi dan penandaan sudah dibaca | Berjalan |
| Aspirasi | Pengajuan aspirasi, dukungan, komentar, riwayat status yang diubah Ketua RT | Berjalan end-to-end |
| SOS darurat | Laporan siaga darurat, kontak darurat pengurus, penanganan status oleh petugas | Berjalan (tanpa push notification) |
| Admin | Panel administrasi | Belum memiliki UI/API |

## Community Rewards & Badges

Rewards adalah fitur pembeda SapuLidi: warga memperoleh apresiasi atas kontribusi
**tenaga fisik gotong royong yang benar-benar dilakukan dan diverifikasi**, bukan
semata-mata kehadiran.

Aturan inti MVP:

- Kegiatan harus ditandai `rewardsEligible` sebelum berlangsung. Rapat, sosialisasi,
  dan kegiatan nonfisik tidak menghasilkan pengajuan kontribusi.
- Kehadiran pada kegiatan layak membuat pengajuan kontribusi, tetapi poin baru masuk
  setelah diverifikasi oleh **Ketua RT** (Koordinator pada MVP belum diberi akses
  verifikasi karena cakupan kewenangannya belum ditetapkan).
- Setiap kontribusi terverifikasi bernilai tetap **2 poin**, dicatat pada ledger
  append-only yang dapat diaudit. Poin bersifat lifetime dan tidak kedaluwarsa.
- Badge diberikan otomatis satu kali per warga: **Relawan Aktif** (5 kegiatan),
  **Sahabat Lingkungan** (10 kegiatan), **Pahlawan Gotong Royong** (20 kegiatan),
  dan **Warga Konsisten** (3 kegiatan layak berturut-turut).
- Ringkasan komunitas warga lain hanya dapat dilihat Ketua RT. Warga hanya melihat
  poin, badge, dan riwayat miliknya. Penegakan dilakukan di backend, bukan hanya UI.
- Katalog hadiah bersifat informatif: Jajanan Sehat (2 poin), Buah Segar (4 poin),
  Paket Makanan Sehat (8 poin), Voucher Diskon Sembako (10 poin), dan Voucher Mitra
  (12 poin). Belum ada transaksi penukaran; penukaran kelak tidak mengurangi total
  poin kontribusi, dan voucher mitra bukan barang yang dibeli dengan poin.

Spesifikasi bisnis terperinci ada di
[`backend/docs/rewards-business-rules.md`](backend/docs/rewards-business-rules.md)
dan ringkasan aturan kerjanya di `AGENTS.md` Bagian 5.6.

## Arsitektur

Alur selalu satu arah dan tidak ada jalan pintas ke database dari klien:

```
Flutter (frontend) → REST API Node.js/Express (backend) → PostgreSQL (database)
                            ├─→ SMTP Brevo (OTP email)
                            ├─→ Server storage privat (selfie absensi, bukti transfer, PDF)
                            └─→ Kanal RSS resmi media (Antara, CNN Indonesia, Tempo)
```

Keputusan arsitektur utama:

- **Frontend** memakai pola feature-first Clean Architecture
  (`data / domain / presentation`) pada 14 fitur. Sembilan fitur telah memiliki
  lapisan `domain` (agenda, aspiration, attendance, emergency, e_letter,
  guest_book, inventory, news, notification); fitur auth, finance, home,
  onboarding, dan rewards masih mengakses datasource langsung dari halaman.
  State klien saat ini lokal per halaman; belum memakai BLoC/Cubit.
- **Backend** berlapis `route → controller → service → policy/repository`, dengan
  validasi request (Zod), autentikasi JWT, otorisasi berbasis peran di server,
  dan parameterized query (`pg`).
- **Warta Terkini** disimpan pada tabel cache `ExternalNews` yang terpisah dari
  `News`. Backend hanya menyimpan judul, ringkasan pendek, gambar, sumber, dan
  tautan artikel asli — isi artikel tidak disalin. Cache disegarkan berkala
  (default 60 menit) dan saat diminta bila kedaluwarsa.
- **Kepercayaan utama adalah verifikasi manusia**: absensi hanya bukti kehadiran;
  poin Rewards diberikan setelah Ketua RT memverifikasi kontribusi fisik.

## Struktur repository

```
sapu-lidi/
├── frontend/     Aplikasi Flutter — UI dan integrasi REST API
├── backend/      REST API Node.js + Express + PostgreSQL
│   ├── openapi/    Kontrak API (OpenAPI, contoh request/response, Postman)
│   └── docs/       Dokumentasi proyek: arsitektur, use case, ADR, paper, presentasi
├── database/     Skema aktual, data demo, migrasi, ERD, dan kamus data
├── .github/      Workflow CI untuk backend dan frontend
├── .gitignore
├── AGENTS.md     Aturan kerja AI agent dan keputusan produk yang disepakati
└── README.md     Dokumen ini
```

Catatan: folder `.github` tetap berada di root karena GitHub hanya membaca workflow
dari lokasi tersebut, dan `AGENTS.md` tetap di root agar aturan kerja proyek terbaca
otomatis oleh tool pengembangan. Urutan tampilan di GitHub selalu folder dulu (urut
abjad), baru berkas.

## Prasyarat

| Kebutuhan | Versi/catatan |
|---|---|
| Flutter | 3.x stable (Dart `>=3.3.0 <4.0.0` sesuai `frontend/pubspec.yaml`) |
| Node.js + npm | Node.js 24.x — versi yang digunakan pada pengembangan |
| PostgreSQL | 14+ |
| Browser | Chrome untuk target Flutter Web |
| Android SDK | Hanya diperlukan bila ingin build APK |

## Panduan menjalankan dari nol

### 1. Siapkan database

```powershell
createdb -h localhost -U postgres sapulidi_db
psql -h localhost -U postgres -d sapulidi_db -v ON_ERROR_STOP=1 -f database/snapshots/schema.sql
psql -h localhost -U postgres -d sapulidi_db -v ON_ERROR_STOP=1 -f database/snapshots/seed-demo-data.sql
```

`schema.sql` adalah skema aktual yang dipakai backend (23 tabel domain + tabel
legacy `_prisma_migrations`). Penjelasan tabel, kolom, dan nilai status ada di
[`database/README.md`](database/README.md) dan
[`database/docs/data-dictionary.md`](database/docs/data-dictionary.md).

### 2. Jalankan backend

```powershell
cd backend
npm install
Copy-Item .env.example .env
# Isi nilai pada .env: DB_PASSWORD, JWT_SECRET, OTP_RESET_SECRET, OTP_HASH_SECRET,
# dan kredensial SMTP Brevo. Jangan pernah commit file .env.
npm run setup:demo-assets          # salin bukti transfer demo ke storage privat
npm run dev
```

Health check: <http://localhost:3000/api/health>

Variabel wajib: `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`,
`JWT_SECRET`, `OTP_RESET_SECRET`, dan `OTP_HASH_SECRET` (tiga secret terakhir
minimal 32 karakter).

Pengaturan tambahan Warta Terkini (opsional, lihat `backend/.env.example`):

- `EXTERNAL_NEWS_AUTO_REFRESH` — `true` secara default; set `false` untuk
  mematikan penyegaran otomatis, misalnya saat pengujian tanpa internet.
- `EXTERNAL_NEWS_REFRESH_MINUTES` — interval penyegaran, minimal 5 menit.

### 3. Jalankan frontend

```powershell
cd frontend
flutter pub get
flutter run -d chrome --web-port 5000
```

Default API adalah `http://localhost:3000/api/v1`. Ubah tanpa mengedit kode melalui
`--dart-define=API_BASE_URL=...`. Pastikan `CORS_ORIGIN` pada `backend/.env` memuat
alamat web yang dipakai (misalnya `http://localhost:5000,http://127.0.0.1:5000`).

Catatan platform:

- Flutter Web berjalan di browser komputer yang sama, sehingga `localhost` menunjuk
  ke backend lokal yang sama.
- Pada emulator Android, `localhost` menunjuk ke emulator; gunakan `10.0.2.2`
  sebagai host backend.
- Pada perangkat fisik, gunakan alamat IP lokal komputer yang menjalankan backend.

Untuk build APK release:

```powershell
cd frontend
flutter build apk --release
```

Hasil build berada di `frontend/build/app/outputs/flutter-apk/app-release.apk`.
Penandatanganan masih memakai konfigurasi default pengembangan; keystore produksi
belum dikonfigurasi.

## Akun demo

Akun berikut berasal dari `database/snapshots/seed-demo-data.sql` dan hanya untuk
pengembangan — jangan dipakai di produksi:

| Peran | Nomor HP | Password |
|---|---|---|
| Warga (Budi) | `081200000001` | `DemoSapuLidi2026!` |
| Ketua RT | `081200000010` | `DemoSapuLidi2026!` |
| Petugas Keamanan | `081200000011` | `DemoSapuLidi2026!` |
| Koordinator | `081200000012` | `DemoSapuLidi2026!` |

## Skrip operasional demo

Seluruh skrip berada di `backend/scripts/` dan dijalankan dari folder `backend/`:

| Perintah | Kegunaan |
|---|---|
| `npm run setup:demo-assets` / `-- --check` | Menyalin berkas bukti transfer demo dari `database/seed-assets/` ke `backend/storage/` (di luar Git); bentuk `--check` hanya memverifikasi |
| `npm run demo:shift-event` | Dry-run peraga: menampilkan rencana menggeser jendela waktu satu event demo agar kegiatan tampak sedang berlangsung (dibutuhkan untuk uji absensi live) |
| `npm run demo:shift-event -- --apply` | Menerapkan pergeseran `mulaiAt`/`selesaiAt` satu event; tidak mengubah riwayat absensi |
| `npm run demo:cleanup-test-data` | Dry-run pemeriksaan sisa data uji berpenanda `(Uji E2E)` |
| `npm run demo:cleanup-test-data -- --apply` | Menghapus data uji tersebut |
| `npm run verify:demo` | Verifikasi cepat data/asset demo (backend harus sudah berjalan) |

## Kontrak API

Kontrak lengkap tersedia di **[`backend/openapi/openapi.yaml`](backend/openapi/openapi.yaml)**
beserta isi pendukung pada folder yang sama:

| Isi | Lokasi |
|---|---|
| Spesifikasi OpenAPI 3.0 | `backend/openapi/openapi.yaml` + `paths/` + `components/` |
| Ringkasan modul API | `backend/openapi/docs/endpoints-overview.md` |
| Format response, kode error, kebijakan versi, alur auth | `backend/openapi/docs/` |
| Contoh request/response per modul | `backend/openapi/examples/` |
| Koleksi dan environment Postman | `backend/openapi/postman/` |

## Basis data

| Aspek | Nilai |
|---|---|
| Tabel domain | 23 |
| Foreign key | 28 |
| Indeks (di luar primary key) | 19 |
| Tipe ENUM | `Role`, `UserStatus` |
| Tabel legacy | `_prisma_migrations` (sisa alat lama, tidak dipakai backend, tidak perlu ditampilkan pada ERD laporan) |

Berkas penting:

| Berkas | Isi |
|---|---|
| `database/snapshots/schema.sql` | Skema aktual PostgreSQL (termasuk tabel Rewards dan cache `ExternalNews`) |
| `database/snapshots/seed-demo-data.sql` | Data demo fiktif: akun, kas, tagihan, agenda, berita, inventaris, surat, tamu, absensi, notifikasi |
| `database/migrations/` | Perubahan incremental: email/verifikasi, status berita, Rewards, cache warta eksternal |
| `database/erd/sapulidi.dbml` + `database/erd/README.md` | Sumber DBML dan spesifikasi ERD per modul |
| `database/docs/data-dictionary.md` | Kamus seluruh tabel dan kolom |
| `database/docs/naming-convention.md` | Konvensi penamaan tabel, kolom, constraint, indeks, migrasi, dan seed |
| `database/legacy/schema-legacy.sql` | **Arsip desain lama — berisi `DROP TABLE`; jangan dijalankan** |

## Pengujian

```powershell
cd frontend
flutter analyze
flutter test

cd ../backend
npm test
npm run verify:demo   # dengan backend sudah berjalan
```

Hasil terakhir yang terverifikasi: **173 test Flutter dan 311 test backend lulus**
tanpa kegagalan. CI pada `.github/workflows` menjalankan analisis dan suite yang
sama untuk perubahan pada `frontend/` dan `backend/` di setiap push/PR.

## Keamanan

- `.env` di-ignore Git dan tidak boleh di-commit; repository hanya memuat
  `.env.example` dengan placeholder.
- Password di-hash dengan bcrypt; OTP disimpan sebagai hash dan memiliki masa
  berlaku, batas percobaan, dan status consumed.
- Seluruh query database memakai parameterized query; otorisasi peran ditegakkan
  di backend (termasuk visibilitas ringkasan komunitas Rewards).
- Foto selfie absensi, bukti transfer, dan PDF disimpan pada storage privat server
  dan hanya disajikan melalui endpoint terautentikasi.
- Jangan menyalin data warga nyata ke seed, fixture, log, atau commit.

## Batasan yang diketahui

- Modul admin belum memiliki UI/API. Agenda masih read-only: pengelolaan event
  belum tersedia di aplikasi, sehingga perubahan jadwal event demo dilakukan
  lewat skrip operasional.
- Belum ada WebSocket/realtime, push notification, WhatsApp, atau SMS untuk SOS;
  laporan tersimpan dipantau pada dashboard petugas dan bukan layanan tanggap
  darurat real-time.
- Belum ada refresh token, endpoint logout server, atau mekanisme pencabutan token.
- E-Surat menerbitkan PDF resmi dan QR setelah disetujui, tetapi belum memakai
  nomor surat resmi atau tanda tangan digital; verifikasi token QR memerlukan login.
- Katalog hadiah Rewards bersifat informatif; transaksi penukaran, mitra, dan
  mekanisme klaim belum ditetapkan. Cakupan kewenangan Koordinator untuk Rewards
  juga belum ditetapkan.
- Deteksi mock GPS pada Flutter Web tidak dapat diandalkan; flag `isMocked` hanya
  dicatat dan tidak otomatis menolak absensi.
- Warta Terkini bergantung pada ketersediaan kanal RSS media; hanya metadata dan
  tautan yang disimpan, sehingga pembaca tetap diarahkan ke situs penerbit asli.
- Beberapa halaman masih menampilkan data simulasi lokal dan diberi label yang jelas.
- Sebagian contoh pada `backend/openapi/examples/` masih berupa placeholder untuk
  modul admin yang belum dibuat.

## Dokumentasi

| Dokumen | Isi |
|---|---|
| `backend/docs/03-develop/architecture/architecture-overview.md` | Arsitektur sistem, alur permintaan, keamanan, deployment, dan sumber diagram Mermaid |
| `backend/docs/02-define/use-case-model.md` | Aktor, 39 use case, skenario rinci, dan berkas PlantUML |
| `backend/docs/04-deliver/demo-runbook.md` | Langkah demonstrasi aplikasi |
| `backend/docs/rewards-business-rules.md` | Spesifikasi bisnis Community Rewards |
| `backend/docs/03-develop/adr/` | Keputusan arsitektur yang dicatat (ADR) |
| `backend/docs/paper/` | Bahan artikel jurnal |
| `backend/docs/presentation/slides/README.md` | Daftar gambar laporan/presentasi dan cara membuatnya |
| `backend/openapi/openapi.yaml` | Kontrak REST API |
| `database/erd/README.md` | Spesifikasi ERD dan diagram Mermaid per modul |
| `database/docs/data-dictionary.md` | Kamus data seluruh tabel |
| `AGENTS.md` | Aturan kerja pengembangan dan keputusan produk yang disepakati |
| `backend/README.md` | Dokumentasi khusus backend |
