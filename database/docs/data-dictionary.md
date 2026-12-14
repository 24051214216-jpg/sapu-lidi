# Kamus Data SapuLidi

Kamus data ini diturunkan dari `database/snapshots/schema.sql` (skema PostgreSQL yang
benar-benar dipakai backend). Gunakan sebagai rujukan nama tabel, kolom, tipe, relasi,
dan nilai status saat menggambar ERD atau menulis bab perancangan basis data.

| Ringkasan | Nilai |
|---|---|
| Tabel domain | 23 |
| Foreign key | 28 |
| Indeks (di luar primary key) | 19 |
| Tipe ENUM | `Role`, `UserStatus` |
| Primary key | `uuid` (satu kolom `id`) pada seluruh tabel domain |
| Penanda waktu | `createdAt`, `updatedAt`, `deletedAt` bertipe `timestamp(3)`; cache `ExternalNews` memakai `timestamp with time zone` |
| Penghapusan | Lunak (`deletedAt`) pada tabel yang membutuhkannya; tidak ada hapus fisik |

> Tabel `_prisma_migrations` adalah sisa alat Prisma lama, tidak dipakai backend, dan
> sebaiknya tidak ditampilkan pada ERD laporan.

## Tipe ENUM

### `Role`

| Nilai |
|---|
| `WARGA` |
| `KOORDINATOR` |
| `BENDAHARA` |
| `KETUA_RT` |
| `PETUGAS_KEAMANAN` |

### `UserStatus`

| Nilai |
|---|
| `PENDING` |
| `AKTIF` |
| `DITOLAK` |

## Tabel per modul

### Akun & Akses

Akun warga/pengurus, OTP email, dan sisa alur OTP login lama.

#### `User`

Akun warga dan pengurus: identitas, kontak, password hash, peran, status, dan blok/nomor rumah.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `nama` | `text` | tidak | — |  |
| `noHp` | `text` | tidak | — | Unik |
| `password` | `text` | tidak | — |  |
| `role` | `public."Role"` | tidak | `'WARGA'::public."Role"` |  |
| `status` | `public."UserStatus"` | tidak | `'PENDING'::public."UserStatus"` |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | — |  |
| `blokRumah` | `text` | ya | — |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |
| `fotoProfil` | `text` | ya | — |  |
| `nik` | `character varying(16)` | ya | — | Unik |
| `noRumah` | `text` | ya | — |  |
| `rt` | `text` | ya | `'05'::text` |  |
| `rw` | `text` | ya | `'08'::text` |  |
| `id` | `uuid` | tidak | — | Primary key |
| `email` | `text` | ya | — |  |
| `emailVerifiedAt` | `timestamp with time zone` | ya | — |  |

#### `AuthOtp`

Kode OTP email untuk registrasi dan reset password (hash, masa berlaku, batas percobaan, waktu konsumsi).

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | Primary key |
| `noHp` | `text` | tidak | — |  |
| `purpose` | `character varying(30)` | tidak | — |  |
| `otpHash` | `text` | tidak | — |  |
| `expiresAt` | `timestamp(3) without time zone` | tidak | — |  |
| `consumedAt` | `timestamp(3) without time zone` | ya | — |  |
| `attempts` | `integer` | tidak | `0` |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `challengeId` | `uuid` | ya | — |  |

#### `AuthLoginChallenge`

Sisa alur login OTP lama. Tidak dipakai backend saat ini; dipertahankan agar riwayat skema utuh.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | `gen_random_uuid()` | Primary key |
| `userId` | `uuid` | tidak | — |  |
| `noHp` | `text` | tidak | — |  |
| `expiresAt` | `timestamp without time zone` | tidak | — |  |
| `consumedAt` | `timestamp without time zone` | ya | — |  |
| `createdAt` | `timestamp without time zone` | tidak | `CURRENT_TIMESTAMP` |  |

### Keuangan

Kas RT, tagihan iuran, dan pembayaran beserta bukti transfer.

#### `CashLedger`

Mutasi kas RT (MASUK/KELUAR) beserta referensi sumber transaksi.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `tanggal` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `jumlah` | `numeric(12,2)` | tidak | — |  |
| `keterangan` | `text` | tidak | — |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |
| `id` | `uuid` | tidak | — | Primary key |
| `tipe` | `text` | tidak | — |  |

#### `Invoice`

Tagihan iuran warga per bulan/tahun, termasuk status dan total tagihan.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `status` | `text` | tidak | `'BELUM_BAYAR'::text` |  |
| `bulan` | `integer` | tidak | — |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |
| `tahun` | `integer` | tidak | — |  |
| `totalTagihan` | `numeric(12,2)` | tidak | — |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | — |  |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `id` | `uuid` | tidak | — | Primary key |

#### `Payment`

Pembayaran tagihan: nominal, bukti transfer, status verifikasi, dan pemilik pembayaran.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `status` | `text` | tidak | `'PENDING'::text` |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `buktiTransfer` | `text` | tidak | — |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |
| `jumlah` | `numeric(12,2)` | tidak | — |  |
| `id` | `uuid` | tidak | — | Primary key |
| `invoiceId` | `uuid` | tidak | — | FK → `Invoice.id` |
| `userId` | `uuid` | tidak | — | FK → `User.id` |

### Agenda

Kegiatan lingkungan dan absensi warga dengan selfie + GPS.

#### `Event`

Agenda kegiatan lingkungan, termasuk jendela absensi, koordinat lokasi, dan penanda kelayakan Rewards.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `judul` | `text` | tidak | — |  |
| `deskripsi` | `text` | tidak | — |  |
| `mulaiAt` | `timestamp(3) without time zone` | tidak | — |  |
| `selesaiAt` | `timestamp(3) without time zone` | tidak | — |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | — |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |
| `latitude` | `double precision` | ya | — |  |
| `lokasi` | `text` | tidak | — |  |
| `longitude` | `double precision` | ya | — |  |
| `rewardsEligible` | `boolean` | tidak | `false` |  |
| `id` | `uuid` | tidak | — | Primary key |

#### `Attendance`

Absensi warga pada satu Event: selfie privat, koordinat GPS, penanda GPS mock.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `waktuAbsen` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `fotoSelfie` | `text` | tidak | — |  |
| `isMocked` | `boolean` | tidak | `false` |  |
| `latitude` | `double precision` | tidak | — |  |
| `longitude` | `double precision` | tidak | — |  |
| `id` | `uuid` | tidak | — | Primary key |
| `eventId` | `uuid` | tidak | — | FK → `Event.id` |
| `userId` | `uuid` | tidak | — | FK → `User.id` |

Kombinasi unik: `(userId, eventId)`.

### Rewards

Kontribusi kerja bakti, ledger poin append-only, dan badge.

#### `RewardContribution`

Pengajuan kontribusi kerja bakti dari satu Attendance; diverifikasi atau ditolak Ketua RT.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | `gen_random_uuid()` | Primary key |
| `attendanceId` | `uuid` | tidak | — | FK → `Attendance.id`; Unik |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `eventId` | `uuid` | tidak | — | FK → `Event.id` |
| `status` | `text` | tidak | `'PENDING'::text` |  |
| `pointsAwarded` | `integer` | tidak | `0` |  |
| `decisionReason` | `text` | ya | — |  |
| `verifiedBy` | `uuid` | ya | — | FK → `User.id` |
| `verifiedAt` | `timestamp(3) without time zone` | ya | — |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |

#### `RewardPointLedger`

Ledger poin append-only: setiap baris mencatat penambahan poin dan kontribusi sumbernya.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | `gen_random_uuid()` | Primary key |
| `contributionId` | `uuid` | tidak | — | FK → `RewardContribution.id` |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `eventId` | `uuid` | tidak | — | FK → `Event.id` |
| `entryType` | `text` | tidak | `'EARNED'::text` |  |
| `points` | `integer` | tidak | — |  |
| `description` | `text` | tidak | — |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |

Kombinasi unik: `(contributionId, entryType)`.

#### `UserBadge`

Badge yang telah diraih warga. Satu badgeKey hanya diberikan satu kali per warga.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | `gen_random_uuid()` | Primary key |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `badgeKey` | `text` | tidak | — |  |
| `contributionId` | `uuid` | ya | — | FK → `RewardContribution.id` |
| `awardedAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |

Kombinasi unik: `(userId, badgeKey)`.

### Informasi

Berita/pengumuman warga dan notifikasi pengguna.

#### `News`

Berita/pengumuman dengan kategori, status terbit, dan penulis.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | Primary key |
| `authorId` | `uuid` | tidak | — | FK → `User.id` |
| `judul` | `text` | tidak | — |  |
| `konten` | `text` | tidak | — |  |
| `kategori` | `text` | tidak | — |  |
| `gambarUrl` | `text` | ya | — |  |
| `status` | `text` | tidak | `'TERBIT'::text` |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | — |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |

#### `Notification`

Notifikasi per pengguna dan status baca.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `judul` | `text` | tidak | — |  |
| `pesan` | `text` | tidak | — |  |
| `isRead` | `boolean` | tidak | `false` |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `id` | `uuid` | tidak | — | Primary key |
| `userId` | `uuid` | tidak | — | FK → `User.id` |

#### `ExternalNews`

Cache berita harian dari kanal RSS resmi media. Terpisah dari `News` agar berita
media tidak tercampur dengan pengumuman RT. Hanya metadata dan tautan artikel asli
yang disimpan; isi artikel tetap berada di situs penerbit.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | `gen_random_uuid()` | Primary key |
| `sumber` | `text` | tidak | - | Nama media, mis. `Antara News` |
| `sumberUrl` | `text` | tidak | - | Situs resmi media |
| `judul` | `text` | tidak | - | Judul berita |
| `ringkasan` | `text` | ya | - | Ringkasan pendek dari deskripsi RSS |
| `gambarUrl` | `text` | ya | - | URL gambar dari kanal RSS |
| `tautan` | `text` | tidak | - | URL artikel asli; unik untuk deduplikasi |
| `kategori` | `text` | ya | - | Kategori kanal RSS bila tersedia |
| `terbitPada` | `timestamp with time zone` | ya | - | Waktu terbit dari RSS |
| `diambilPada` | `timestamp with time zone` | tidak | `CURRENT_TIMESTAMP` | Waktu terakhir ditarik |
| `createdAt` | `timestamp with time zone` | tidak | `CURRENT_TIMESTAMP` | - |
| `updatedAt` | `timestamp with time zone` | tidak | `CURRENT_TIMESTAMP` | - |

### Layanan Warga

E-surat, buku tamu, inventaris & peminjaman, serta SOS.

#### `Letter`

Pengajuan surat warga: jenis, keperluan, status, token QR verifikasi, dan berkas PDF.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | Primary key |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `jenisSurat` | `text` | tidak | — |  |
| `keperluan` | `text` | tidak | — |  |
| `status` | `text` | tidak | `'PENDING'::text` |  |
| `qrToken` | `text` | ya | — | Unik |
| `filePdf` | `text` | ya | — |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | — |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |

#### `Guest`

Laporan kunjungan tamu (buku tamu) beserta periode menginap.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | Primary key |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `namaTamu` | `text` | tidak | — |  |
| `nikTamu` | `text` | tidak | — |  |
| `hubungan` | `text` | tidak | — |  |
| `tglMulai` | `timestamp(3) without time zone` | tidak | — |  |
| `tglSelesai` | `timestamp(3) without time zone` | tidak | — |  |
| `status` | `text` | tidak | `'MENGINAP'::text` |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |

#### `Asset`

Inventaris peralatan RT: stok total, stok tersedia, kondisi, dan kategori.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `namaAset` | `text` | tidak | — |  |
| `kondisi` | `text` | tidak | `'BAIK'::text` |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |
| `kategori` | `text` | tidak | — |  |
| `stokTersedia` | `integer` | tidak | — |  |
| `stokTotal` | `integer` | tidak | — |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | — |  |
| `id` | `uuid` | tidak | — | Primary key |

#### `AssetLoan`

Peminjaman aset oleh warga beserta status persetujuan/pengembalian.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `status` | `text` | tidak | `'DIAJUKAN'::text` |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |
| `jumlahPinjam` | `integer` | tidak | — |  |
| `tanggalMulai` | `timestamp(3) without time zone` | tidak | — |  |
| `tanggalSelesai` | `timestamp(3) without time zone` | tidak | — |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | — |  |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `id` | `uuid` | tidak | — | Primary key |
| `assetId` | `uuid` | tidak | — | FK → `Asset.id` |

#### `SosRequest`

Laporan darurat (SOS) warga: kategori, lokasi, dan status penanganan.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | Primary key |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `kategori` | `text` | tidak | — |  |
| `latitude` | `double precision` | tidak | — |  |
| `longitude` | `double precision` | tidak | — |  |
| `status` | `text` | tidak | `'MENUNGGU'::text` |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | — |  |

### Aspirasi

Aspirasi warga, dukungan, komentar, dan riwayat status.

#### `Aspiration`

Aspirasi warga: judul, isi, kategori, status, dan tanggapan pengurus.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | Primary key |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `judul` | `text` | tidak | — |  |
| `isi` | `text` | tidak | — |  |
| `kategori` | `text` | tidak | — |  |
| `status` | `text` | tidak | `'DIAJUKAN'::text` |  |
| `gambarUrl` | `text` | ya | — |  |
| `gambarCaption` | `text` | ya | — |  |
| `tanggapan` | `text` | ya | — |  |
| `tanggapanOleh` | `text` | ya | — |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |
| `updatedAt` | `timestamp(3) without time zone` | tidak | — |  |
| `deletedAt` | `timestamp(3) without time zone` | ya | — |  |

#### `AspirationSupport`

Dukungan warga terhadap aspirasi; unik per aspirasi + warga.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | Primary key |
| `aspirationId` | `uuid` | tidak | — | FK → `Aspiration.id` |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |

Kombinasi unik: `(userId, aspirationId)`.

#### `AspirationComment`

Komentar warga pada aspirasi.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | Primary key |
| `aspirationId` | `uuid` | tidak | — | FK → `Aspiration.id` |
| `userId` | `uuid` | tidak | — | FK → `User.id` |
| `isi` | `text` | tidak | — |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |

#### `AspirationStatusHistory`

Jejak audit perubahan status aspirasi beserta pelaku dan alasan.

| Kolom | Tipe | Null | Default | Catatan |
|---|---|---|---|---|
| `id` | `uuid` | tidak | — | Primary key |
| `aspirationId` | `uuid` | tidak | — | FK → `Aspiration.id` |
| `fromStatus` | `text` | ya | — |  |
| `toStatus` | `text` | tidak | — |  |
| `changedBy` | `uuid` | tidak | — | FK → `User.id` |
| `alasan` | `text` | ya | — |  |
| `createdAt` | `timestamp(3) without time zone` | tidak | `CURRENT_TIMESTAMP` |  |

## Indeks

| Tabel | Indeks | Kolom/ekspresi | Unik | Sebagian |
|---|---|---|---|---|
| `Attendance` | `Attendance_userId_eventId_key` | `userId`, `eventId` | ya | tidak |
| `AuthOtp` | `AuthOtp_expiresAt_idx` | `expiresAt` | tidak | tidak |
| `AuthOtp` | `AuthOtp_noHp_purpose_idx` | `noHp`, `purpose` | tidak | tidak |
| `Letter` | `Letter_qrToken_key` | `qrToken` | ya | tidak |
| `User` | `User_email_lower_unique_idx` | `lower(btrim(email))` | ya | ya |
| `User` | `User_nik_key` | `nik` | ya | tidak |
| `User` | `User_noHp_key` | `noHp` | ya | tidak |
| `RewardContribution` | `RewardContribution_attendanceId_key` | `attendanceId` | ya | tidak |
| `RewardContribution` | `RewardContribution_user_status_created_idx` | `userId`, `status`, `"createdAt"` | tidak | tidak |
| `RewardContribution` | `RewardContribution_status_created_idx` | `status`, `"createdAt"` | tidak | tidak |
| `RewardContribution` | `RewardContribution_eventId_idx` | `eventId` | tidak | tidak |
| `RewardPointLedger` | `RewardPointLedger_contributionId_entryType_key` | `contributionId`, `entryType` | ya | tidak |
| `RewardPointLedger` | `RewardPointLedger_user_created_idx` | `userId`, `"createdAt"` | tidak | tidak |
| `RewardPointLedger` | `RewardPointLedger_eventId_idx` | `eventId` | tidak | tidak |
| `UserBadge` | `UserBadge_userId_badgeKey_key` | `userId`, `badgeKey` | ya | tidak |
| `UserBadge` | `UserBadge_user_awarded_idx` | `userId`, `"awardedAt"` | tidak | tidak |
| `ExternalNews` | `ExternalNews_tautan_key` | `tautan` | ya | tidak |
| `ExternalNews` | `ExternalNews_terbitPada_idx` | `"terbitPada"` | tidak | tidak |
| `ExternalNews` | `ExternalNews_sumber_idx` | `sumber` | tidak | tidak |

## Daftar relasi (foreign key)

| Tabel anak | Kolom | Tabel induk | Bentuk relasi |
|---|---|---|---|
| `AssetLoan` | `assetId` | `Asset.id` | banyak-ke-satu |
| `AssetLoan` | `userId` | `User.id` | banyak-ke-satu |
| `Aspiration` | `userId` | `User.id` | banyak-ke-satu |
| `AspirationSupport` | `aspirationId` | `Aspiration.id` | banyak-ke-satu |
| `AspirationSupport` | `userId` | `User.id` | banyak-ke-satu |
| `AspirationComment` | `aspirationId` | `Aspiration.id` | banyak-ke-satu |
| `AspirationComment` | `userId` | `User.id` | banyak-ke-satu |
| `AspirationStatusHistory` | `aspirationId` | `Aspiration.id` | banyak-ke-satu |
| `AspirationStatusHistory` | `changedBy` | `User.id` | banyak-ke-satu |
| `Attendance` | `eventId` | `Event.id` | banyak-ke-satu |
| `Attendance` | `userId` | `User.id` | banyak-ke-satu |
| `Guest` | `userId` | `User.id` | banyak-ke-satu |
| `Invoice` | `userId` | `User.id` | banyak-ke-satu |
| `Letter` | `userId` | `User.id` | banyak-ke-satu |
| `News` | `authorId` | `User.id` | banyak-ke-satu |
| `Notification` | `userId` | `User.id` | banyak-ke-satu |
| `Payment` | `invoiceId` | `Invoice.id` | banyak-ke-satu |
| `Payment` | `userId` | `User.id` | banyak-ke-satu |
| `RewardContribution` | `attendanceId` | `Attendance.id` | satu-ke-satu (kolom FK unik) |
| `RewardContribution` | `userId` | `User.id` | banyak-ke-satu |
| `RewardContribution` | `eventId` | `Event.id` | banyak-ke-satu |
| `RewardContribution` | `verifiedBy` | `User.id` | banyak-ke-satu |
| `RewardPointLedger` | `contributionId` | `RewardContribution.id` | banyak-ke-satu |
| `RewardPointLedger` | `userId` | `User.id` | banyak-ke-satu |
| `RewardPointLedger` | `eventId` | `Event.id` | banyak-ke-satu |
| `UserBadge` | `userId` | `User.id` | banyak-ke-satu |
| `UserBadge` | `contributionId` | `RewardContribution.id` | banyak-ke-satu |
| `SosRequest` | `userId` | `User.id` | banyak-ke-satu |
