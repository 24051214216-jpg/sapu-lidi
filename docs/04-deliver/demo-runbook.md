# Panduan Demo SapuLidi

Dokumen ini adalah langkah operasional untuk mendemonstrasikan aplikasi dari
kondisi repository saat ini. Isinya hanya fitur yang benar-benar berjalan,
bukan rencana.

## Yang didemonstrasikan

| Fitur | Bukti | Status |
|---|---|---|
| Login nomor HP + password | Halaman login, `POST /auth/login` | Berjalan |
| Profil warga dari database | `GET /auth/me`, `PATCH /auth/me` (ubah nama), nama/blok/rumah tampil di dashboard | Berjalan |
| Sesi tersimpan | Tutup lalu buka aplikasi, langsung masuk dashboard | Berjalan |
| Kas RT dan iuran | `GET /finance/summary`, kartu saldo, tagihan, riwayat, `POST /finance/payments` (bukti), verifikasi pengurus, `GET /finance/cash-report.pdf` | Berjalan |
| Buku tamu | Form, `GET/POST /guests`, `PATCH /guests/{id}/checkout` | Berjalan |
| E-Surat | Form, `GET /letters/types`, `GET/POST /letters`, `PATCH /letters/{id}/status`, `GET /letters/{id}/pdf`, `GET /letters/{id}/receipt.pdf` | Berjalan |
| Inventaris | Form, `GET /inventory/assets`, `GET /inventory/assets/{id}`, `GET/POST /loans`, `PATCH /loans/{id}/status` | Berjalan |
| SOS | Form, `GET/POST /emergencies`, `GET /emergencies/contacts`, `PATCH /emergencies/{id}/status` | Berjalan |
| Agenda | `GET /events`, `GET /events/{id}` (read-only) | Berjalan |
| Absensi | `GET/POST /attendances` (multipart), `GET /attendances/{id}/photo` | Berjalan |
| Rewards & Badges | `GET /rewards/me`, `GET /rewards/public`, `GET /rewards/pending`, `POST /rewards/contributions`, `PATCH /rewards/contributions/{id}/verify` | Berjalan (MVP) |
| Berita | `GET/POST /news`, `PUT/PATCH/DELETE /news/{id}` | Berjalan |
| Notifikasi | `GET /notifications`, `GET /notifications/unread-count`, `PATCH /notifications/{id}/read`, `PATCH /notifications/read-all` | Berjalan |
| Aspirasi | `GET/POST /aspirations`, dukungan, komentar, status Ketua RT | Berjalan |
| Logout | Kembali ke onboarding dan sesi lokal dihapus | Berjalan |

Seluruh modul pada alur utama sudah terhubung ke backend; modul admin
belum memiliki UI/API. Jangan mengklaim fitur admin sudah tersedia.

## Persiapan sekali di awal

```powershell
# 1. Database dari repository
createdb -h localhost -U postgres sapulidi_db
psql -h localhost -U postgres -d sapulidi_db -v ON_ERROR_STOP=1 -f database/snapshots/schema.sql
psql -h localhost -U postgres -d sapulidi_db -v ON_ERROR_STOP=1 -f database/snapshots/seed-demo-data.sql

# 2. Backend
cd backend
npm install
Copy-Item .env.example .env
# Isi DB_PASSWORD, JWT_SECRET, OTP_RESET_SECRET, OTP_HASH_SECRET (min. 32 karakter)

# 3. Frontend
cd ..\frontend
flutter pub get
```

`database/snapshots/schema.sql` hanya boleh dijalankan pada database kosong
karena berisi `CREATE TABLE`. Untuk database yang sudah berisi data, cukup
jalankan `seed-demo-data.sql` (bersifat menambah, tidak menghapus).

Setelah seed, salin aset demo ke storage privat (folder `backend/storage/`
tidak di-commit):

```powershell
cd backend
npm run setup:demo-assets
```

Perintah ini menyalin bukti transfer demo ke
`backend/storage/payments/demo/bukti-transfer-november.jpg` sehingga
pengurus dapat membuka bukti pada lembar verifikasi pembayaran.

## Menjalankan saat demo

Terminal 1:

```powershell
cd backend
npm run dev
```

Pastikan <http://localhost:3000/api/health> menampilkan `success: true`.

Terminal 2:

```powershell
cd frontend
flutter run -d chrome --web-port 5000
```

Pastikan `CORS_ORIGIN` di `backend/.env` memuat `http://localhost:5000`.

## Akun demo

| Field | Nilai |
|---|---|
| Nomor HP | `081200000001` |
| Password | `DemoSapuLidi2026!` |
| Nama di dashboard | Budi Santoso (Demo) |
| Blok / nomor rumah | A / 1 |

## Alur demo 5 menit

1. **Onboarding** — tunjukkan halaman pembuka dan tekan "Mulai".
2. **Login** — masuk dengan akun demo. Jelaskan bahwa login hanya memakai
   nomor HP dan password; OTP email hanya untuk registrasi dan lupa password.
3. **Dashboard** — tunjukkan sapaan bernama, blok/nomor rumah, status akun,
   dan kartu kas. Saldo, tagihan aktif, dan status iuran berasal dari
   PostgreSQL, bukan angka contoh.
4. **Keuangan** — buka tab Keuangan. Tunjukkan:
   - saldo kas lingkungan,
   - total pemasukan dan pengeluaran,
   - tagihan aktif beserta statusnya,
   - riwayat pembayaran.
   Tarik layar ke bawah untuk memuat ulang data. Jika login sebagai Ketua RT
   atau Koordinator, tunjukkan antrean **Verifikasi Pembayaran**, buka bukti
   transfer, lalu jelaskan bahwa tombol Terima mengubah tagihan menjadi LUNAS
   dan menambah kas; tombol Tolak mengembalikan tagihan ke BELUM_BAYAR.
5. **Buku Tamu** — buka menu Buku Tamu. Isi form (nama tamu, NIK 16 digit,
   hubungan, tanggal menginap), setujui pernyataan, lalu konfirmasi. Tunjukkan
   bahwa laporan langsung muncul di tab "Daftar & Riwayat" dan tombol
   "Tandai Selesai" memindahkan tamu ke riwayat. NIK tampil tersamarkan.
   Refresh halaman untuk membuktikan data berasal dari PostgreSQL.
6. **E-Surat** — buka menu E-Surat. Pilih salah satu dari 5 kategori surat,
   tulis keperluan minimal 10 karakter, lalu kirim. Tunjukkan dialog berhasil
   dengan ID pengajuan dan status awal "Menunggu Verifikasi". Buka Riwayat
   Pengajuan untuk melihat data tersimpan dari PostgreSQL. Jelaskan bahwa
   perubahan status dilakukan Ketua RT. Setelah status `SELESAI`, aplikasi
   menerbitkan PDF surat resmi beserta QR Code yang dapat diunduh pemilik
   atau pengurus; verifikasi token QR masih memerlukan login.
7. **Inventaris** - buka menu Inventaris. Tunjukkan katalog dari database
   (Tenda Lipat 3x3, Kursi Plastik, Speaker Portabel, Mesin Pemotong
   Rumput, cangkul, sekop, sapu halaman, tikar lipat, terop kegiatan, dan
   gerobak sorong/arko) beserta stok tersedia. Klik nama aset untuk melihat detail.
   Untuk aset dengan stok tersedia, buka form pinjam, pilih jumlah, pilih
   tanggal mulai dan pengembalian (maks. 3 hari), setujui ketentuan, lalu
   kirim. Buka Riwayat Peminjaman untuk melihat pengajuan baru. Jelaskan
   bahwa status `DIAJUKAN` dapat diproses Ketua RT (setujui/menolak), dan
   setelah `DISETUJUI` boleh ditandai `DIKEMBALIKAN`; stok berubah
   sesuai status.
8. **Agenda & Absensi** — sebelum masuk ke halaman ini, pastikan jendela event
   demo masih berlangsung (lihat "Persiapan 15 menit sebelum presentasi").
   Buka menu Layanan lalu "Agenda Kegiatan"
   (atau kartu agenda di Beranda). Tunjukkan daftar kegiatan dari
   database beserta chip statusnya (Akan Datang/Berlangsung/Selesai,
   diturunkan dari jadwal). Ketuk kegiatan demonstrasi yang sedang
   berlangsung ("Kerja Bakti Hari Ini (Demo)"), lalu "Absen Sekarang":
   ambil selfie dari kamera, ambil lokasi GPS, dan kirim. Server
   memvalidasi radius 100 meter terhadap titik kegiatan dan mencatat
   waktu absensi dari server. Di browser desktop, pemilih kamera dapat
   menampilkan pilihan berkas — jelaskan batasannya dengan jujur di
   presentasi. Buka "Riwayat Absensi" untuk melihat catatan dan foto
   selfie yang hanya dapat dibuka akun berwenang. Pada kegiatan kerja bakti
   yang ditandai layak Rewards, absensi membuat pengajuan kontribusi
   `PENDING` secara otomatis; poin baru masuk setelah Ketua RT
   memverifikasinya. Buka **Profil → Rewards & Badges** sebagai warga untuk
   melihat poin, badge, riwayat, dan ledger, lalu login Ketua RT untuk
   membuka antrean verifikasi. Jelaskan bahwa agenda tetap read-only
   (belum ada endpoint kelola kegiatan) dan deteksi mock GPS di web tidak
   dapat diandalkan.
9. **SOS** - dari dashboard buka tombol SOS. Pilih kategori, ketuk
   "Ambil Lokasi GPS" (izinkan akses lokasi; bila ditolak, isi koordinat
   manual, misalnya latitude `-7.335000` dan longitude `112.740000`),
   lalu tahan tombol SOS selama 3 detik dan konfirmasi. Halaman status
   menampilkan laporan tersimpan dengan status awal "Menunggu". Jelaskan
   dengan jujur: belum ada push notification/WhatsApp/SMS, jadi laporan
   yang tersimpan bukan jaminan petugas sudah menerima bantuan.
   Bila waktu memungkinkan, login dengan akun demo petugas keamanan
   (`081200000011` / `DemoSapuLidi2026!`), buka "Dashboard Petugas",
   ketuk laporan, lalu "Tandai Sedang Diproses" dan "Tandai Selesai";
   kembali ke akun warga dan muat ulang status untuk melihat perubahan
   beserta waktu terakhir diubah.
10. **Registrasi (opsional, jika email siap)** - tunjukkan form registrasi dan
   jelaskan alur OTP ke email. Jangan mendaftar dengan email yang tidak bisa
   diakses saat demo.
11. **Sesi** - tutup tab lalu buka lagi `http://localhost:5000`; aplikasi
   langsung membuka dashboard tanpa login ulang.
12. **Logout** - tunjukkan bahwa sesi lokal dihapus dan pengguna kembali ke
    onboarding.

## Persiapan 15 menit sebelum presentasi

Jalankan dari folder `backend/`:

```powershell
# 1. Pastikan berkas bukti transfer demo tersedia
npm run setup:demo-assets -- --check

# 2. Geser jendela event absensi demo agar sedang berlangsung.
#    Tanpa --apply hanya menampilkan rencana (dry-run).
npm run demo:shift-event -- --apply
# Atau atur waktu eksplisit:
# npm run demo:shift-event -- --start "2026-12-13T19:00:00+07:00" --duration-hours 3 --apply

# 3. Periksa kesiapan backend dan data demo
npm run verify:demo
```

Skrip pergeseran hanya mengubah `mulaiAt`/`selesaiAt` satu event demo.
ID event dan seluruh riwayat absensi tetap dipertahankan. Jika ada sisa data
uji, periksa dengan `npm run demo:cleanup-test-data` (dry-run) sebelum
menghapus.

## Jika ada masalah saat demo

| Gejala | Penyebab umum | Tindakan |
|---|---|---|
| Dashboard kosong / "Belum tersedia" | Backend mati atau token kedaluwarsa | Cek `/api/health`, login ulang |
| Login gagal | Salah password atau akun belum aktif | Pakai akun demo; cek `status` dan `emailVerifiedAt` di database |
| Data keuangan kosong | Seed belum dijalankan | Jalankan `seed-demo-data.sql` |
| Bukti transfer gagal dimuat | Aset demo belum disalin ke storage | Jalankan `npm run setup:demo-assets`, lalu muat ulang antrean |
| Tombol "Absen Sekarang" tidak muncul | Jendela event demo sudah lewat | Jalankan `npm run demo:shift-event -- --apply` |
| Buku tamu kosong | Belum ada laporan milik akun demo | Buat satu laporan tamu lewat form, lalu refresh |
| E-surat kosong | Belum ada pengajuan milik akun demo | Ajukan satu surat lewat form, lalu buka Riwayat Pengajuan |
| Tombol SOS tidak mengirim / "Terlalu banyak permintaan SOS" | Koordinat belum diisi, izin lokasi ditolak, atau rate limit pengiriman SOS | Ambil lokasi GPS atau isi koordinat manual yang sah; tunggu 1 menit bila terkena rate limit |
| Error CORS di console browser | Origin tidak terdaftar | Tambahkan `http://localhost:5000` ke `CORS_ORIGIN`, restart backend |
| `flutter run` gagal build web | Cache atau Wasm dry run | `flutter clean && flutter pub get`; build manual dengan `flutter build web --no-wasm-dry-run` |
| OTP email tidak terkirim | Kredensial Brevo salah atau tanpa internet | Lewati bagian registrasi, fokus ke login dan keuangan |

## Checklist 10 menit sebelum presentasi

- [ ] PostgreSQL berjalan dan `sapulidi_db` berisi akun demo.
- [ ] `npm run dev` berjalan tanpa error.
- [ ] `/api/health` merespons.
- [ ] Flutter Web terbuka di port 5000.
- [ ] Login akun demo berhasil dan saldo tampil.
- [ ] `npm run setup:demo-assets -- --check` melaporkan semua aset tersedia.
- [ ] Jendela event "Kerja Bakti Hari Ini (Demo)" sudah digeser dan berstatus berlangsung.
- [ ] `npm run verify:demo` di `backend/` menampilkan tujuh belas pemeriksaan OK.
- [ ] Sesi tersimpan setelah refresh browser.
- [ ] Tab lain ditutup agar notifikasi tidak mengganggu.
- [ ] Ukuran jendela browser disiapkan (mode perangkat mobile) agar layout rapi.

## Kalimat batasan yang jujur

Jika ditanya tentang modul lain, jawab bahwa saat ini yang sudah terhubung
end-to-end adalah autentikasi, profil, keuangan (termasuk unggah bukti,
verifikasi pengurus, dan PDF kas), buku tamu, e-surat (PDF + QR setelah
disetujui), inventaris, SOS, agenda (read-only), absensi, berita, notifikasi,
dan aspirasi. Modul admin belum memiliki UI/API. Agenda belum dapat dikelola
dari aplikasi. Verifikasi QR surat masih memerlukan login. Database dan API
sudah dipisahkan sehingga penambahan modul tidak mengubah arsitektur.
