# Database SapuLidi (PostgreSQL)

Database adalah sumber data tunggal untuk SapuLidi. Flutter **tidak pernah** terhubung
langsung ke database; hanya backend Node.js (`pg`) yang boleh mengaksesnya.

Dokumen ini menjelaskan kondisi database yang **benar-benar dipakai backend saat ini**,
bukan desain yang pernah direncanakan.

## Ringkasan file

| File | Fungsi |
|---|---|
| `snapshots/schema.sql` | Skema aktual saat ini (termasuk tabel Rewards dan cache warta eksternal). Dibuat dengan `pg_dump --schema-only` dari database pengembangan. |
| `snapshots/seed-demo-data.sql` | Data demo fiktif: akun demo, kas RT, tagihan, agenda, berita, inventaris, surat, tamu, absensi, notifikasi. |
| `seed-assets/` | Aset demo yang ikut repository (mis. bukti transfer) dan disalin ke `backend/storage/` oleh `npm run setup:demo-assets`. |
| `migrations/` | Perubahan incremental setelah baseline (mis. kolom email, verifikasi email, status berita, Rewards, dan cache warta eksternal). |
| `legacy/schema-legacy.sql` | **Arsip** desain lama 30 tabel snake_case. Berisi `DROP TABLE ... CASCADE`; **jangan dijalankan**. |
| `erd/README.md` | Spesifikasi ERD: diagram Mermaid per modul, tabel relasi, cara membuat gambar, dan checklist untuk laporan. |
| `erd/sapulidi.dbml` | Definisi DBML siap tempel ke <https://dbdiagram.io> untuk menghasilkan ERD penuh (PNG/SVG). |
| `docs/data-dictionary.md` | Kamus data lengkap: kolom, tipe, nullability, default, indeks, dan daftar relasi. |
| `docs/naming-convention.md` | Konvensi penamaan tabel, kolom, constraint, indeks, migrasi, dan seed. |
| `docs/dbeaver-connection-guide.md` | Panduan koneksi DBeaver (belum diisi). |

## Kondisi aktual

- Nama tabel dan kolom memakai **PascalCase / camelCase** dengan tanda kutip, contoh
  `public."User"`, `"noHp"`, `"createdAt"`. Ini hasil desain Prisma lama yang sekarang
  diakses langsung lewat `pg`. Query SQL wajib mengutip identifier tersebut.
- Tipe ENUM yang ada: `public."Role"` dan `public."UserStatus"`.
- `_prisma_migrations` masih ada sebagai sisa riwayat, tetapi Prisma **tidak dipakai**
  (`backend/prisma/schema.prisma` kosong). Jangan mengandalkan Prisma untuk migrasi.
- Seluruh modul pada alur utama (keuangan, agenda, berita, surat, tamu, inventaris,
  absensi, SOS, notifikasi, aspirasi, Rewards) sudah memiliki endpoint backend. Modul admin
  belum memiliki UI/API.

### Peta tabel

| Modul | Tabel | Kolom kunci |
|---|---|---|
| Akun | `User` | `id`, `nama`, `noHp`, `email`, `password`, `role`, `status`, `blokRumah`, `noRumah`, `emailVerifiedAt` |
| OTP | `AuthOtp` | `noHp`, `purpose`, `otpHash`, `expiresAt`, `attempts`, `consumedAt` |
| OTP lama | `AuthLoginChallenge` | Sisa alur login OTP; tidak dipakai lagi |
| Keuangan | `CashLedger`, `Invoice`, `Payment` | `tipe` (`MASUK`/`KELUAR`), `status` invoice/payment |
| Agenda | `Event` | `judul`, `mulaiAt`, `selesaiAt`, `lokasi`, `rewardsEligible` |
| Absensi | `Attendance` | `eventId`, `userId`, `fotoSelfie`, `latitude`, `longitude` |
| Rewards | `RewardContribution`, `RewardPointLedger`, `UserBadge` | `attendanceId` unik, `status`, `pointsAwarded`, `entryType`, `badgeKey` unik per user |
| Berita | `News` | `authorId`, `judul`, `konten`, `kategori` |
| Warta media | `ExternalNews` | `sumber`, `judul`, `tautan` unik, `terbitPada`, `diambilPada` |
| Surat | `Letter` | `userId`, `jenisSurat`, `keperluan`, `status`, `qrToken` |
| Buku tamu | `Guest` | `userId`, `namaTamu`, `nikTamu`, `tglMulai`, `tglSelesai` |
| Inventaris | `Asset`, `AssetLoan` | `stokTotal`, `stokTersedia`, `status` peminjaman |
| Notifikasi | `Notification` | `userId`, `judul`, `pesan`, `isRead` |
| SOS | `SosRequest` | `userId`, `kategori`, `latitude`, `longitude`, `status` |

Nilai status yang dipakai seed dan backend:

- `CashLedger.tipe`: `MASUK`, `KELUAR`
- `Invoice.status`: `BELUM_BAYAR`, `MENUNGGU_VERIFIKASI`, `LUNAS`
- `Payment.status`: `PENDING`, `DITERIMA`, `DITOLAK`
- `Letter.status`: `PENDING`, `DIPROSES`, `SELESAI`, `DITOLAK`
- `AssetLoan.status`: `DIAJUKAN`, `DISETUJUI`, `DITOLAK`, `DIKEMBALIKAN`
- `Guest.status`: `MENGINAP`, `SELESAI`
- `SosRequest.status`: `MENUNGGU`, `DIPROSES`, `SELESAI`
- `RewardContribution.status`: `PENDING`, `VERIFIED`, `REJECTED`
- `RewardPointLedger.entryType`: `EARNED` (MVP)
- `UserBadge.badgeKey`: `RELAWAN_AKTIF`, `SAHABAT_LINGKUNGAN`, `PAHLAWAN_GOTONG_ROYONG`, `WARGA_KONSISTEN`

## Cara membangun database dari nol

Prasyarat: PostgreSQL 14+ terpasang (proyek ini diuji pada PostgreSQL 18) dan
`psql` tersedia. Ganti `sapulidi_db` bila memakai nama lain, lalu sesuaikan `DB_NAME`
pada `backend/.env`.

```powershell
# 1. Buat database kosong
createdb -h localhost -U postgres sapulidi_db

# 2. Buat struktur tabel
psql -h localhost -U postgres -d sapulidi_db -v ON_ERROR_STOP=1 -f database/snapshots/schema.sql

# 3. Isi data demo (opsional, hanya untuk pengembangan)
psql -h localhost -U postgres -d sapulidi_db -v ON_ERROR_STOP=1 -f database/snapshots/seed-demo-data.sql

# 4. Salin aset demo ke storage privat backend
cd backend
npm run setup:demo-assets
cd ..

# 5. Verifikasi
psql -h localhost -U postgres -d sapulidi_db -c "SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public';"
```

Hasil yang benar untuk langkah 5: **24** (23 tabel domain + `_prisma_migrations`).

Seed pembayaran demo menunjuk `demo/bukti-transfer-november.jpg`; berkas
sumbernya ada di `database/seed-assets/payments/demo/` dan disalin ke
`backend/storage/payments/demo/`. `backend/storage/` di-ignore Git, jadi
langkah 4 perlu dijalankan ulang setelah clone.

`schema.sql` tidak memakai `DROP`, jadi hanya berjalan pada database kosong. Bila database
sudah ada dan ingin dibuat ulang, hapus dulu database tersebut secara sadar (perintah
`DROP DATABASE` **tidak** dijalankan otomatis oleh skrip mana pun di repository ini).

### Alternatif lewat DBeaver

1. Klik kanan koneksi PostgreSQL > **SQL Editor** > **New SQL script**.
2. Buka `database/snapshots/schema.sql`, lalu **Alt+X** (Execute script).
3. Ulangi untuk `database/snapshots/seed-demo-data.sql`.
4. Refresh (F5) dan buka *Schemas > public > Tables*.

## Akun demo

Data demo membuat satu akun warga terverifikasi:

| Field | Nilai |
|---|---|
| Nomor HP | `081200000001` |
| Password | `DemoSapuLidi2026!` |
| Email | `warga.demo@example.com` |
| Status | `AKTIF`, email terverifikasi |

Akun ini **hanya untuk pengembangan dan demonstrasi**. Jangan dipakai di lingkungan
produksi, dan jangan menambahkan akun admin dengan password lemah ke dalam seed.

Seed bersifat idempotent: semua baris memakai UUID tetap dan `ON CONFLICT DO NOTHING`,
sehingga aman dijalankan ulang tanpa menggandakan data. Seed tidak menghapus atau
mengubah data warga yang sudah ada.

## Migrasi

`migrations/` berisi perubahan setelah baseline:

| File | Isi |
|---|---|
| `20261125_add_user_email.sql` | Kolom `email` dan indeks unik case-insensitive |
| `20261210_add_registration_email_verification.sql` | Kolom `emailVerifiedAt` dan label OTP `REGISTRATION` |
| `20261213_add_rewards.sql` | Kolom `Event.rewardsEligible`, tabel `RewardContribution`, `RewardPointLedger`, dan `UserBadge` |

Urutan penerapan pada database baru: `schema.sql` → `seed-demo-data.sql`. Migrasi email di
atas **sudah tercakup** di `schema.sql`, jadi tidak perlu dijalankan ulang; file migrasi
disimpan agar riwayat perubahan tetap dapat ditelusuri. Migrasi Rewards juga tercakup di
`schema.sql` untuk database baru. Untuk database yang sudah terisi, jalankan
`20261213_add_rewards.sql` secara sadar — migrasi ini idempotent dan hanya menambah
kolom/tabel/index serta mengklasifikasikan Event seed demo.

## Aturan keamanan data

- Jangan menjalankan `ALTER`, `DROP`, atau `TRUNCATE` pada database yang berisi data warga
  nyata tanpa persetujuan dan backup.
- Password dan OTP hanya disimpan sebagai hash (bcrypt untuk password, HMAC untuk OTP).
- Jangan menyalin data warga ke seed, fixture, atau log.
- Jangan menyimpan kredensial database di repository; gunakan `backend/.env`
  (sudah di-ignore) dan `backend/.env.example` untuk contoh.

## Dokumentasi yang tersedia dan yang belum

Sudah tersedia:

- `erd/README.md` — spesifikasi ERD, diagram Mermaid per modul, kardinalitas, dan checklist.
- `erd/sapulidi.dbml` — sumber DBML untuk dbdiagram.io (ekspor PNG/SVG).
- `docs/data-dictionary.md` — kamus data seluruh tabel dan kolom.
- `docs/naming-convention.md` — aturan penamaan dan indeks unik penting.

Belum selesai:

- `docs/dbeaver-connection-guide.md` masih kosong.
- `erd/sapulidi-erd.png` dan `erd/sapulidi-erd.drawio` masih kosong. Hasil ekspor ERD
  (dbdiagram.io atau DBeaver) dapat disimpan ke nama berkas tersebut agar laporan dan
  repository memakai gambar yang sama.

## Hubungan dengan Prisma

Prisma tidak dipakai saat ini. `backend/prisma/schema.prisma` kosong dan backend memakai
`pg` dengan query parameter. Bila Prisma diaktifkan kembali, jalankan `prisma db pull`
terhadap database ini agar model sesuai, lalu jangan mencampur migrasi Prisma dengan
folder `database/migrations/`.
