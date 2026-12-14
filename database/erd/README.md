# ERD SapuLidi — bahan gambar dan sumber render

ERD di bawah diturunkan dari skema PostgreSQL aktual (`database/snapshots/schema.sql`):
**23 tabel domain, 28 foreign key, 19 indeks, 2 tipe ENUM**.
Daftar lengkap kolom ada di `database/docs/data-dictionary.md`.

## Cara membuat gambar ERD

| Cara | Langkah | Keluaran |
|---|---|---|
| dbdiagram.io (paling rapi untuk laporan) | Buka <https://dbdiagram.io>, tempel isi `database/erd/sapulidi.dbml`, atur tata letak, lalu **Export → PNG/SVG** | ERD penuh dengan garis relasi dan kardinalitas |
| Mermaid (GitHub/VS Code) | Buka file ini di VS Code dengan ekstensi Mermaid, atau lihat di GitHub, lalu tangkap layar atau ekspor | Diagram per modul |
| draw.io | Impor DBML/PlantUML lewat *Arrange → Insert → Advanced → PlantUML*, atau gambar manual mengikuti tabel relasi | Diagram yang dapat diedit |
| DBeaver | Klik kanan database `sapulidi_db` → **ER Diagram** (butuh koneksi aktif) | ERD otomatis dari database nyata |

> Untuk laporan, ERD penuh hasil dbdiagram.io biasanya lebih terbaca daripada Mermaid
> dengan 23 tabel. Mermaid di bawah berguna untuk memeriksa relasi per modul.

## ERD ringkas seluruh modul

```mermaid
erDiagram
  Asset {
    text namaAset
    text kategori
    int stokTersedia
    int stokTotal
    uuid id PK
  }
  AssetLoan {
    text status
    int jumlahPinjam
    uuid userId FK
    uuid id PK
    uuid assetId FK
  }
  Aspiration {
    uuid id PK
    uuid userId FK
    text judul
    text status
  }
  AspirationSupport {
    uuid id PK
    uuid aspirationId FK
    uuid userId FK
  }
  AspirationComment {
    uuid id PK
    uuid aspirationId FK
    uuid userId FK
    text isi
  }
  AspirationStatusHistory {
    uuid id PK
    uuid aspirationId FK
    text fromStatus
    text toStatus
    uuid changedBy FK
  }
  Attendance {
    timestamp waktuAbsen
    bool isMocked
    float latitude
    float longitude
    uuid id PK
    uuid eventId FK
    uuid userId FK
  }
  AuthLoginChallenge {
    uuid id PK
    text noHp
    timestamp expiresAt
  }
  AuthOtp {
    uuid id PK
    text noHp
    string purpose
    timestamp expiresAt
    timestamp consumedAt
  }
  CashLedger {
    decimal jumlah
    text keterangan
    uuid id PK
    text tipe
  }
  Event {
    text judul
    timestamp mulaiAt
    timestamp selesaiAt
    text lokasi
    bool rewardsEligible
    uuid id PK
  }
  Guest {
    uuid id PK
    uuid userId FK
    text namaTamu
    timestamp tglMulai
    timestamp tglSelesai
    text status
  }
  Invoice {
    text status
    int bulan
    int tahun
    decimal totalTagihan
    uuid userId FK
    uuid id PK
  }
  Letter {
    uuid id PK
    uuid userId FK
    text jenisSurat
    text status
    text qrToken
  }
  News {
    uuid id PK
    uuid authorId FK
    text judul
    text kategori
    text status
  }
  ExternalNews {
    uuid id PK
    text sumber
    text judul
    text tautan
    timestamp terbitPada
  }
  Notification {
    text judul
    bool isRead
    uuid id PK
    uuid userId FK
  }
  Payment {
    text status
    decimal jumlah
    uuid id PK
    uuid invoiceId FK
    uuid userId FK
  }
  RewardContribution {
    uuid id PK
    uuid attendanceId FK
    uuid userId FK
    uuid eventId FK
    text status
    int pointsAwarded
    uuid verifiedBy FK
  }
  RewardPointLedger {
    uuid id PK
    uuid contributionId FK
    uuid userId FK
    uuid eventId FK
    text entryType
    int points
  }
  UserBadge {
    uuid id PK
    uuid userId FK
    text badgeKey
    uuid contributionId FK
    timestamp awardedAt
  }
  SosRequest {
    uuid id PK
    uuid userId FK
    text kategori
    float latitude
    text status
  }
  User {
    text nama
    text noHp
    Role role
    UserStatus status
    uuid id PK
  }
  Asset ||--o{ AssetLoan : "assetId"
  User ||--o{ AssetLoan : "userId"
  User ||--o{ Aspiration : "userId"
  Aspiration ||--o{ AspirationSupport : "aspirationId"
  User ||--o{ AspirationSupport : "userId"
  Aspiration ||--o{ AspirationComment : "aspirationId"
  User ||--o{ AspirationComment : "userId"
  Aspiration ||--o{ AspirationStatusHistory : "aspirationId"
  User ||--o{ AspirationStatusHistory : "changedBy"
  Event ||--o{ Attendance : "eventId"
  User ||--o{ Attendance : "userId"
  User ||--o{ Guest : "userId"
  User ||--o{ Invoice : "userId"
  User ||--o{ Letter : "userId"
  User ||--o{ News : "authorId"
  User ||--o{ Notification : "userId"
  Invoice ||--o{ Payment : "invoiceId"
  User ||--o{ Payment : "userId"
  Attendance ||--o| RewardContribution : "attendanceId"
  User ||--o{ RewardContribution : "userId"
  Event ||--o{ RewardContribution : "eventId"
  User ||--o{ RewardContribution : "verifiedBy"
  RewardContribution ||--o{ RewardPointLedger : "contributionId"
  User ||--o{ RewardPointLedger : "userId"
  Event ||--o{ RewardPointLedger : "eventId"
  User ||--o{ UserBadge : "userId"
  RewardContribution ||--o{ UserBadge : "contributionId"
  User ||--o{ SosRequest : "userId"
```

## ERD per modul

### Akun & Akses

Akun warga/pengurus, OTP email, dan sisa alur OTP login lama.

```mermaid
erDiagram
  User {
    text nama
    text noHp
    Role role
    UserStatus status
    uuid id PK
  }
  AuthOtp {
    uuid id PK
    text noHp
    string purpose
    timestamp expiresAt
    timestamp consumedAt
  }
  AuthLoginChallenge {
    uuid id PK
    text noHp
    timestamp expiresAt
  }
```

### Keuangan

Kas RT, tagihan iuran, dan pembayaran beserta bukti transfer.

```mermaid
erDiagram
  CashLedger {
    decimal jumlah
    text keterangan
    uuid id PK
    text tipe
  }
  Invoice {
    text status
    int bulan
    int tahun
    decimal totalTagihan
    uuid userId FK
    uuid id PK
  }
  Payment {
    text status
    decimal jumlah
    uuid id PK
    uuid invoiceId FK
    uuid userId FK
  }
  Invoice ||--o{ Payment : "invoiceId"
```

Relasi ke modul lain:

- `Invoice.userId` → `User.id` (garis antar-modul)
- `Payment.userId` → `User.id` (garis antar-modul)

### Agenda

Kegiatan lingkungan dan absensi warga dengan selfie + GPS.

```mermaid
erDiagram
  Event {
    text judul
    timestamp mulaiAt
    timestamp selesaiAt
    text lokasi
    bool rewardsEligible
    uuid id PK
  }
  Attendance {
    timestamp waktuAbsen
    bool isMocked
    float latitude
    float longitude
    uuid id PK
    uuid eventId FK
    uuid userId FK
  }
  Event ||--o{ Attendance : "eventId"
```

Relasi ke modul lain:

- `Attendance.userId` → `User.id` (garis antar-modul)

### Rewards

Kontribusi kerja bakti, ledger poin append-only, dan badge.

```mermaid
erDiagram
  RewardContribution {
    uuid id PK
    uuid attendanceId FK
    uuid userId FK
    uuid eventId FK
    text status
    int pointsAwarded
    uuid verifiedBy FK
  }
  RewardPointLedger {
    uuid id PK
    uuid contributionId FK
    uuid userId FK
    uuid eventId FK
    text entryType
    int points
  }
  UserBadge {
    uuid id PK
    uuid userId FK
    text badgeKey
    uuid contributionId FK
    timestamp awardedAt
  }
  RewardContribution ||--o{ RewardPointLedger : "contributionId"
  RewardContribution ||--o{ UserBadge : "contributionId"
```

Relasi ke modul lain:

- `RewardContribution.attendanceId` → `Attendance.id` (garis antar-modul)
- `RewardContribution.userId` → `User.id` (garis antar-modul)
- `RewardContribution.eventId` → `Event.id` (garis antar-modul)
- `RewardContribution.verifiedBy` → `User.id` (garis antar-modul)
- `RewardPointLedger.userId` → `User.id` (garis antar-modul)
- `RewardPointLedger.eventId` → `Event.id` (garis antar-modul)
- `UserBadge.userId` → `User.id` (garis antar-modul)

### Informasi

Berita/pengumuman warga, cache warta media, dan notifikasi pengguna.

```mermaid
erDiagram
  News {
    uuid id PK
    uuid authorId FK
    text judul
    text kategori
    text status
  }
  ExternalNews {
    uuid id PK
    text sumber
    text judul
    text tautan
    timestamp terbitPada
  }
  Notification {
    text judul
    bool isRead
    uuid id PK
    uuid userId FK
  }
```

Relasi ke modul lain:

- `News.authorId` → `User.id` (garis antar-modul)
- `Notification.userId` → `User.id` (garis antar-modul)
- `ExternalNews` tidak memiliki foreign key; tabel cache mandiri dengan `tautan` unik.

### Layanan Warga

E-surat, buku tamu, inventaris & peminjaman, serta SOS.

```mermaid
erDiagram
  Letter {
    uuid id PK
    uuid userId FK
    text jenisSurat
    text status
    text qrToken
  }
  Guest {
    uuid id PK
    uuid userId FK
    text namaTamu
    timestamp tglMulai
    timestamp tglSelesai
    text status
  }
  Asset {
    text namaAset
    text kategori
    int stokTersedia
    int stokTotal
    uuid id PK
  }
  AssetLoan {
    text status
    int jumlahPinjam
    uuid userId FK
    uuid id PK
    uuid assetId FK
  }
  SosRequest {
    uuid id PK
    uuid userId FK
    text kategori
    float latitude
    text status
  }
  Asset ||--o{ AssetLoan : "assetId"
```

Relasi ke modul lain:

- `Letter.userId` → `User.id` (garis antar-modul)
- `Guest.userId` → `User.id` (garis antar-modul)
- `AssetLoan.userId` → `User.id` (garis antar-modul)
- `SosRequest.userId` → `User.id` (garis antar-modul)

### Aspirasi

Aspirasi warga, dukungan, komentar, dan riwayat status.

```mermaid
erDiagram
  Aspiration {
    uuid id PK
    uuid userId FK
    text judul
    text status
  }
  AspirationSupport {
    uuid id PK
    uuid aspirationId FK
    uuid userId FK
  }
  AspirationComment {
    uuid id PK
    uuid aspirationId FK
    uuid userId FK
    text isi
  }
  AspirationStatusHistory {
    uuid id PK
    uuid aspirationId FK
    text fromStatus
    text toStatus
    uuid changedBy FK
  }
  Aspiration ||--o{ AspirationSupport : "aspirationId"
  Aspiration ||--o{ AspirationComment : "aspirationId"
  Aspiration ||--o{ AspirationStatusHistory : "aspirationId"
```

Relasi ke modul lain:

- `Aspiration.userId` → `User.id` (garis antar-modul)
- `AspirationSupport.userId` → `User.id` (garis antar-modul)
- `AspirationComment.userId` → `User.id` (garis antar-modul)
- `AspirationStatusHistory.changedBy` → `User.id` (garis antar-modul)

## Kardinalitas yang perlu dijelaskan di laporan

| Relasi | Kardinalitas | Bukti pada skema |
|---|---|---|
| `User` → `Attendance` | 1 : N | Satu warga banyak absensi, tetapi unik `(userId, eventId)` mencegah absen ganda pada kegiatan yang sama. |
| `Attendance` → `RewardContribution` | 1 : 0..1 | Unique index `RewardContribution_attendanceId_key` menjamin satu absensi hanya menghasilkan satu pengajuan. |
| `RewardContribution` → `RewardPointLedger` | 1 : N | Unik `(contributionId, entryType)`. Pada MVP entryType hanya `EARNED`, sehingga efektif 1 : 1. |
| `User` → `UserBadge` | 1 : N | Unik `(userId, badgeKey)` membuat satu jenis badge hanya sekali per warga. |
| `Invoice` → `Payment` | 1 : N | Satu tagihan dapat memiliki beberapa percobaan pembayaran; backend hanya menerima satu sebagai `DITERIMA`. |
| `Event` → `Attendance` | 1 : N | Satu kegiatan dihadiri banyak warga. Event dengan `rewardsEligible = false` tidak menghasilkan pengajuan kontribusi. |
| `Aspiration` → `AspirationSupport` | 1 : N | Unik `(userId, aspirationId)` membuat satu warga hanya mendukung sekali. |

## Checklist ERD untuk laporan

- [ ] 23 tabel domain tampil, termasuk 3 tabel Rewards, 4 tabel aspirasi, dan cache warta media.
- [ ] Primary key dan foreign key terlihat sebagai garis relasi, bukan hanya kolom.
- [ ] Nama tabel/kolom sama persis dengan `schema.sql` (PascalCase/camelCase).
- [ ] Kardinalitas 1:1 (`Attendance`→`RewardContribution`) dibedakan dari 1:N.
- [ ] Kolom kunci (`attendanceId` unik, `userId`+`badgeKey` unik) diberi catatan.
- [ ] `_prisma_migrations` dihilangkan atau diberi keterangan "sisa alat lama".
- [ ] Legenda modul dijelaskan pada keterangan gambar.
