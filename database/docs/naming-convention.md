# Konvensi Penamaan Database SapuLidi

Dokumen ini merangkum aturan penamaan yang dipakai pada `database/snapshots/schema.sql`.
Tujuannya agar ERD, kamus data, query, dan kode backend konsisten.

## 1. Tabel

- Memakai **PascalCase** dan selalu dikutip: `public."User"`, `public."AssetLoan"`.
- Nama tabel berupa kata benda tunggal untuk entitas (`User`, `Asset`, `Event`).
- Tabel penghubung/riwayat tetap tunggal dengan akhiran yang jelas:
  `AspirationSupport`, `AspirationComment`, `AspirationStatusHistory`.
- Tabel bawaan alat lain diberi awalan garis bawah: `_prisma_migrations` (bukan bagian
  domain, tidak dipakai backend).

## 2. Kolom

- Memakai **camelCase** dan dikutip: `"noHp"`, `"createdAt"`, `"totalTagihan"`.
- Primary key selalu bernama `id` bertipe `uuid`.
- Foreign key memakai nama entitas + `Id`: `"userId"`, `"eventId"`, `"invoiceId"`,
  `"attendanceId"`, `"contributionId"`.
- Kolom boolean diawali kata sifat/status: `isRead`, `isMocked`, `rewardsEligible`.
- Penanda waktu: `createdAt`, `updatedAt`, `deletedAt`, serta waktu domain
  (`waktuAbsen`, `mulaiAt`, `selesaiAt`, `verifiedAt`, `awardedAt`, `tanggalMulai`).
- Penghapusan lunak memakai `deletedAt`; tidak ada penghapusan fisik pada tabel yang
  memilikinya.
- Nominal uang memakai `numeric(12,2)`: `jumlah`, `totalTagihan`.
- Koordinat memakai `double precision`: `latitude`, `longitude`.

## 3. Tipe

| Kebutuhan | Tipe | Contoh kolom |
|---|---|---|
| Identifier | `uuid` | `id`, `userId` |
| Teks bebas | `text` | `nama`, `judul`, `keterangan` |
| Teks berbatas | `character varying(n)` | `purpose` (30), `nik` (16) |
| Bilangan bulat | `integer` | `stokTotal`, `bulan`, `tahun`, `attempts` |
| Uang | `numeric(12,2)` | `jumlah`, `totalTagihan` |
| Waktu | `timestamp(3)` | `createdAt`, `waktuAbsen` |
| Waktu berzona | `timestamp with time zone` | `emailVerifiedAt` |
| Koordinat | `double precision` | `latitude`, `longitude` |
| Status terbatas | `text` + nilai tetap, atau ENUM PostgreSQL | `status`, `role` |

ENUM PostgreSQL hanya dipakai untuk `public."Role"` dan `public."UserStatus"`. Status modul
lain disimpan sebagai `text` dengan nilai yang dijaga backend (lihat `database/README.md`).

## 4. Constraint dan indeks

| Jenis | Pola nama | Contoh |
|---|---|---|
| Primary key | `<Tabel>_pkey` | `RewardContribution_pkey` |
| Unique constraint | `<Tabel>_<kolom>_key` | `AspirationSupport_userId_aspirationId_key` |
| Foreign key | `<Tabel>_<kolom>_fkey` | `Payment_invoiceId_fkey` |
| Unique index | `<Tabel>_<kolom>_key` atau `<Tabel>_<tujuan>_idx` | `Attendance_userId_eventId_key`, `User_email_lower_unique_idx` |
| Indeks biasa | `<Tabel>_<kolom>_idx` | `RewardPointLedger_eventId_idx` |

Indeks unik dipakai untuk aturan anti-duplikasi penting:

- `Attendance_userId_eventId_key` — satu warga satu absensi per kegiatan.
- `RewardContribution_attendanceId_key` — satu absensi satu pengajuan kontribusi.
- `RewardPointLedger_contributionId_entryType_key` — satu entri per jenis transaksi.
- `UserBadge_userId_badgeKey_key` — satu badge hanya sekali per warga.
- `User_noHp_key`, `User_nik_key`, serta indeks unik `lower(btrim(email))` untuk email.

## 5. Migrasi dan seed

- Nama berkas migrasi: `YYYYMMDD_keterangan_singkat.sql`, misalnya
  `20261213_add_rewards.sql`.
- Migrasi harus **idempotent** (`IF NOT EXISTS`) dan tidak destruktif.
- Seed memakai UUID tetap dan `ON CONFLICT DO NOTHING` agar aman dijalankan berulang.
- Seed tidak boleh memuat data warga nyata maupun kredensial produksi.

## 6. Hal yang harus dihindari

- Membuat tabel atau kolom baru tanpa memperbarui `schema.sql`, kamus data, dan ERD.
- Menulis query tanpa mengutip identifier (`"User"` bukan `user`; `user` adalah kata kunci
  SQL dan akan merujuk ke objek lain).
- Memakai `DROP TABLE` pada skrip yang dijalankan rutin. Berkas
  `database/legacy/schema-legacy.sql` berisi `DROP ... CASCADE`; berkas itu **arsip** dan
  tidak boleh dijalankan.
