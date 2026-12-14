# Arsitektur Sistem SapuLidi

Dokumen ini menggambarkan **arsitektur yang benar-benar diimplementasikan** pada repository,
bukan rencana. Setiap komponen yang disebut memiliki bukti berupa berkas di repository.

Dokumen terkait:

- ERD dan relasi tabel: `database/erd/README.md`
- Kamus data: `database/docs/data-dictionary.md`
- Use case dan aktor: `backend/docs/02-define/use-case-model.md`
- Kontrak API: `backend/openapi/openapi.yaml`
- Aturan kerja pengembangan: `AGENTS.md`

## 1. Ringkasan

SapuLidi adalah aplikasi klien–server tiga lapisan:

1. **Klien Flutter** (`frontend/`) untuk Android dan Web.
2. **REST API Node.js/Express** (`backend/`) yang berdiri sendiri sebagai proses terpisah.
3. **PostgreSQL** (`database/`) sebagai satu-satunya sumber data.

Klien tidak pernah mengakses database secara langsung. Semua data melewati API dengan
autentikasi Bearer JWT. Email OTP dikirim melalui SMTP Brevo. Berkas privat (foto selfie
absensi dan bukti transfer) disimpan di storage server dan hanya disajikan melalui endpoint
terautentikasi.

### Diagram konteks

```mermaid
flowchart LR
    W["Warga"]:::actor
    K["Ketua RT"]:::actor
    Ko["Koordinator"]:::actor
    P["Petugas Keamanan"]:::actor

    App["Aplikasi SapuLidi<br/>Flutter (Android & Web)"]
    API["REST API SapuLidi<br/>Node.js + Express"]
    DB[("PostgreSQL<br/>sapulidi_db")]
    Mail["SMTP Brevo<br/>email OTP"]
    Store["Storage privat<br/>selfie & bukti transfer"]
    Rss["Kanal RSS media<br/>Antara, CNN Indonesia, Tempo"]

    W --> App
    K --> App
    Ko --> App
    P --> App

    App -->|"HTTPS / JSON + JWT<br/>/api/v1"| API
    API -->|"pg Pool<br/>query berparameter"| DB
    API -->|"Nodemailer"| Mail
    API -->|"baca/tulis berkas"| Store
    API -->|"tarik RSS berkala<br/>cache metadata berita"| Rss

    classDef actor fill:#E8F5EE,stroke:#006130,color:#006130
```

## 2. Arsitektur komponen

```mermaid
flowchart TB
    subgraph Klien["Klien Flutter (frontend/)"]
        direction TB
        UI["presentation/<br/>pages & widgets"]
        Dom["domain/<br/>entity, usecase,<br/>kontrak repository<br/>(9 fitur)"]
        RepoImpl["data/repositories<br/>implementasi kontrak"]
        DS["data/datasources<br/>pemanggilan HTTP"]
        MD["data/models<br/>parsing JSON"]
        Core["core/<br/>api_endpoints, dio_client,<br/>secure_storage, theme, widgets"]
        UI --> Dom
        UI -->|"fitur tanpa domain"| DS
        Dom --> RepoImpl
        RepoImpl --> DS
        DS --> MD
        UI --> Core
        DS --> Core
    end

    subgraph Server["REST API (backend/src)"]
        direction TB
        R["routes/v1<br/>13 modul"]
        MW["middlewares<br/>auth, rate limit, upload"]
        C["controllers<br/>validasi request"]
        S["services<br/>aturan bisnis"]
        Pol["policies<br/>otorisasi per peran"]
        Repo["repositories<br/>query SQL"]
        Prov["providers & utils<br/>email OTP, PDF, QR, JWT, geo"]
        R --> MW --> C --> S
        S --> Pol
        S --> Repo
        S --> Prov
    end

    subgraph Data["Data (database/)"]
        PG[("PostgreSQL public schema<br/>23 tabel domain + 1 legacy")]
    end

    DS -->|"HTTP JSON"| R
    Repo -->|"pg Pool"| PG
    Prov -->|"SMTP"| Mail["Brevo SMTP"]
    S -->|"tarik RSS berkala"| Rss["Kanal RSS resmi media"]
```

### Tanggung jawab komponen

| Lapisan | Komponen | Tanggung jawab | Bukti berkas |
|---|---|---|---|
| Klien | `core/network` | Klien HTTP Dio, base URL `/api/v1`, timeout, penanganan error | `frontend/lib/core/network/dio_client.dart` |
| Klien | `core/storage` | Menyimpan access token dan profil sesi | `frontend/lib/core/storage/secure_storage.dart` |
| Klien | `features/*/data` | Datasource per modul dan model parsing JSON | mis. `frontend/lib/features/rewards/data/` |
| Klien | `features/*/presentation` | Halaman, widget, dan state lokal per layar | mis. `frontend/lib/features/rewards/presentation/pages/` |
| Klien | `core/widgets`, `core/theme` | Komponen dan tema reusable (Plus Jakarta Sans, hijau `#006130`) | `frontend/lib/core/theme/` |
| API | `routes/v1` | Pemetaan endpoint ke controller, pemasangan middleware | `backend/src/routes/v1/*.routes.js` |
| API | `middlewares` | Verifikasi JWT, rate limit, unggah berkas | `backend/src/middlewares/` |
| API | `controllers` | Validasi input (Zod), pemanggilan service, format respons | `backend/src/controllers/` |
| API | `services` | Aturan bisnis, transaksi, orkestrasi antar-repository | `backend/src/services/` |
| API | `policies` | Otorisasi berbasis peran dan kepemilikan data | `backend/src/policies/` |
| API | `repositories` | Query SQL berparameter ke PostgreSQL | `backend/src/repositories/` |
| API | `providers`, `utils` | Email OTP, PDF, QR, JWT, hash, geofence | `backend/src/providers/`, `backend/src/utils/` |
| API | Warta terkini | Penarik RSS berkala, parser, deduplikasi tautan, dan cache `ExternalNews` | `backend/src/services/external_news.service.js` |
| Data | `snapshots/schema.sql` | Definisi tabel, enum, constraint, indeks | `database/snapshots/schema.sql` |
| Data | `snapshots/seed-demo-data.sql` | Data demo fiktif dan idempotent | `database/snapshots/seed-demo-data.sql` |
| Data | `migrations/` | Perubahan skema incremental | `database/migrations/` |

Catatan implementasi: tidak ada BLoC/Cubit maupun paket state management; setiap halaman
mengelola state dengan `StatefulWidget`. Sembilan fitur memiliki lapisan `domain`
(entity, kontrak repository, usecase) beserta implementasi repository pada `data/`:
agenda, aspiration, attendance, emergency, e_letter, guest_book, inventory, news, dan
notification. Fitur lain (auth, finance, home, onboarding, rewards) memakai datasource
langsung dari halaman tanpa lapisan domain. Fitur berita kini memiliki dua sumber terpisah:
berita/pengumuman RT pada tabel `News` dan warta harian media pada cache `ExternalNews`.

Catatan integrasi warta terkini: backend menarik kanal RSS resmi Antara News, CNN
Indonesia, dan Tempo tanpa API key. Hanya judul, ringkasan pendek, gambar, nama sumber,
dan tautan artikel asli yang disimpan; isi artikel tidak disalin. Cache disegarkan saat
diminta bila lebih dari 60 menit, ditambah penyegaran otomatis berkala selama server
berjalan. Bila seluruh kanal gagal, cache lama tetap disajikan agar halaman tidak kosong.

## 3. Struktur folder aktual

```text
sapu-lidi/
├── frontend/lib/
│   ├── core/            constants, network, storage, theme, widgets
│   ├── features/        agenda, aspiration, attendance, auth, emergency,
│   │                    e_letter, finance, guest_book, home, inventory,
│   │                    news, notification, onboarding, rewards
│   └── main.dart
├── backend/src/
│   ├── app.js           helmet, CORS, JSON limit, mount /api/v1, error handler
│   ├── server.js        entrypoint HTTP
│   ├── config/          env, database pool, upload, cors, jwt
│   ├── routes/v1/       13 berkas route
│   ├── middlewares/     auth, rate limiter, upload
│   ├── controllers/     satu berkas per modul
│   ├── services/        aturan bisnis
│   ├── repositories/    query SQL
│   ├── validators/      skema Zod
│   ├── policies/        otorisasi per peran
│   ├── providers/       email OTP
│   └── utils/           jwt, hash, geo, pdf, qr, transaksi
├── database/            snapshots, migrations, erd, docs, seed-assets
├── api/                 OpenAPI, contoh request/response, Postman
└── .github/workflows/   CI backend dan frontend
```

## 4. Alur permintaan

### 4.1 Login warga

```mermaid
sequenceDiagram
    autonumber
    participant F as Flutter
    participant A as API /auth/login
    participant D as PostgreSQL

    F->>A: POST nomor HP + password
    A->>D: SELECT "User" WHERE "noHp"
    D-->>A: baris pengguna
    A->>A: bcrypt.compare + cek status AKTIF
    A-->>F: 200 accessToken + profil publik
    F->>F: simpan token di secure storage
    F->>A: GET /auth/me (Bearer token)
    A->>D: SELECT profil berdasarkan id
    A-->>F: profil terbaru
```

### 4.2 Absensi kegiatan dan verifikasi kontribusi Rewards

Alur ini adalah inti penelitian: poin hanya diberikan setelah kontribusi fisik diverifikasi.

```mermaid
sequenceDiagram
    autonumber
    participant W as Warga (Flutter)
    participant A as API
    participant D as PostgreSQL
    participant K as Ketua RT (Flutter)

    W->>A: POST /attendances (selfie + GPS)
    A->>D: ambil Event + koordinat
    A->>A: cek jendela waktu, geofence 100 m, absen ganda
    alt di luar radius / duplikat
        A-->>W: 4xx + foto dihapus
    else valid
        A->>D: INSERT Attendance
        A->>D: INSERT RewardContribution PENDING (jika rewardsEligible)
        A-->>W: 201 absensi tersimpan
    end

    K->>A: GET /rewards/pending
    A-->>K: daftar pengajuan PENDING
    K->>A: PATCH /rewards/contributions/{id}/verify (VERIFIED)
    A->>D: BEGIN
    A->>D: UPDATE kontribusi + verifikator + waktu
    A->>D: INSERT RewardPointLedger (EARNED, 2 poin)
    A->>D: hitung kegiatan terverifikasi + streak, INSERT UserBadge
    A->>D: COMMIT
    A-->>K: 200 ringkasan terbaru
    W->>A: GET /rewards/me
    A-->>W: poin, badge, riwayat kontribusi, ledger
```

### 4.3 Pembayaran iuran

```mermaid
sequenceDiagram
    autonumber
    participant W as Warga
    participant A as API /finance
    participant D as PostgreSQL
    participant P as Pengurus

    W->>A: POST /finance/payments (multipart bukti transfer)
    A->>D: INSERT Payment PENDING + Invoice MENUNGGU_VERIFIKASI
    P->>A: GET /finance/payments/pending
    P->>A: PATCH /finance/payments/{id}/verify
    A->>D: BEGIN: Payment DITERIMA + Invoice LUNAS + CashLedger MASUK
    A->>D: COMMIT
    A-->>P: 200 status terbaru
```

Poin penting: pembaruan status pembayaran dan mutasi kas dilakukan dalam **satu transaksi**
(`backend/src/utils/transaction.js`) agar kas tidak bertambah dua kali.

## 5. Keamanan dan batas kepercayaan

| Aspek | Implementasi | Bukti |
|---|---|---|
| Autentikasi | JWT Bearer pada seluruh endpoint kecuali register/login/OTP | `backend/src/middlewares/auth.middleware.js` |
| Penyimpanan token | Secure Storage di perangkat, bukan `SharedPreferences` | `frontend/lib/core/storage/secure_storage.dart` |
| Password | Hash bcryptjs | `backend/src/services/auth.service.js` |
| Otorisasi | Policy per modul, ditegakkan di server | `backend/src/policies/` |
| Rate limit | Login, OTP, dan SOS dibatasi | `backend/src/middlewares/rate_limiter.middleware.js` |
| Header & payload | Helmet, CORS terbatas, JSON maksimum 10 kb | `backend/src/app.js` |
| Unggah berkas | Jenis dan ukuran dibatasi, disimpan di storage privat | `backend/src/config/upload.config.js` |
| Berkas privat | Foto selfie dan bukti transfer hanya lewat endpoint terautentikasi | `/attendances/{id}/photo`, `/finance/payments/{id}/proof` |
| SQL injection | Query berparameter (`pg`) | `backend/src/repositories/` |
| Rahasia | Hanya lewat `.env`; repository memuat `.env.example` | `backend/.env.example` |

Kepercayaan utama: **verifikasi manusia**. Absensi hanya bukti kehadiran; poin Rewards
diberikan setelah Ketua RT memverifikasi kontribusi fisik. Data selfie/GPS tidak dijadikan
bukti tunggal.

## 6. Deployment

```mermaid
flowchart LR
    subgraph Perangkat["Perangkat pengguna"]
        APK["APK Android"]
        WEB["Browser (Flutter Web)"]
    end

    subgraph Server["Server aplikasi"]
        RP["Reverse proxy + TLS"] --> API["Node.js Express :3000"]
        API --> FS["backend/storage (privat)"]
    end

    DB[("PostgreSQL :5432")]
    SMTP["Brevo SMTP :587"]

    APK --> RP
    WEB --> RP
    API --> DB
    API --> SMTP
```

Kondisi pengembangan saat ini: backend dan database berjalan di komputer yang sama
(`http://localhost:3000`), Flutter Web pada port 5000, emulator Android memakai
`10.0.2.2` untuk menjangkau host. Untuk produksi, base URL harus memakai HTTPS, storage
idealnya dipindah ke object storage privat, dan database dipisahkan dari server aplikasi.

## 7. Spesifikasi gambar arsitektur untuk laporan

Bagian ini menjadi daftar kerja saat menyusun gambar pada naskah.

### Gambar 1 — Arsitektur sistem (wajib)

- Isi: tiga lapisan (klien Flutter, REST API, PostgreSQL) + dua layanan eksternal
  (SMTP Brevo, storage privat).
- Harus tampak: arah panah permintaan, protokol (`HTTPS/JSON`, `pg`, `SMTP`), dan penanda
  bahwa klien **tidak** terhubung langsung ke database.
- Sumber: diagram pada Bagian 1.
- Keterangan gambar: "Gambar 1. Arsitektur tiga lapis SapuLidi; klien hanya berkomunikasi
  dengan REST API, sedangkan akses basis data terbatas pada lapisan server."

### Gambar 2 — Komponen internal API

- Isi: `routes → middlewares → controllers → services → repositories` dengan `policies`
  dan `providers` sebagai pendukung.
- Tujuan: menunjukkan pemisahan tanggung jawab dan letak otorisasi.
- Sumber: diagram pada Bagian 2.

### Gambar 3 — Alur verifikasi Rewards

- Isi: sequence diagram pada Bagian 4.2, termasuk transaksi database.
- Tujuan: menegaskan poin hanya lahir dari verifikasi, bukan dari kehadiran atau membuka
  aplikasi.
- Keterangan gambar harus menyebut nilai 2 poin per kegiatan dan ledger append-only.

### Gambar 4 — Deployment

- Isi: perangkat pengguna, reverse proxy TLS, API, storage privat, PostgreSQL, SMTP.
- Sertakan catatan keterbatasan: satu server, tanpa message queue, tanpa WebSocket.

### Cara membuat gambar

1. **Mermaid** (paling cepat): salin blok `mermaid` di dokumen ini ke
   <https://mermaid.live>, lalu *Actions → PNG/SVG*. Hasilnya siap ditempel ke Word.
2. **draw.io** (<https://app.diagrams.net>): gambar ulang mengikuti daftar komponen di atas;
   simpan berkasnya sebagai `arsitektur.drawio` di folder `backend/docs/presentation/slides/`.
3. **PlantUML**: gunakan kotak `package` untuk setiap lapisan bila ingin gaya UML resmi.

Semua gambar sebaiknya memakai palet yang sama: hijau `#006130` untuk klien,
biru `#1D4ED8` untuk API, abu `#4B5563` untuk basis data, dan oranye `#B45309` untuk
layanan eksternal.

## 8. Keterbatasan yang harus dinyatakan di laporan

- Tidak ada WebSocket/realtime; pembaruan status bergantung pada permintaan klien.
- Tidak ada push notification; notifikasi hanya tampil di dalam aplikasi.
- Pengelolaan Event belum memiliki UI/API tulis (data kegiatan berasal dari seed/migrasi).
- Katalog hadiah bersifat informatif; belum ada transaksi penukaran.
- Warta terkini bergantung pada ketersediaan kanal RSS media; hanya metadata dan tautan
  yang di-cache, sehingga pembaca tetap diarahkan ke situs penerbit asli.
- Modul admin belum memiliki UI/API.
- State klien masih lokal per halaman; belum memakai BLoC/Cubit atau paket state management.
- Lapisan domain baru diterapkan pada 9 fitur; fitur auth, finance, home, onboarding, dan
  rewards masih mengakses datasource langsung.
- Deployment masih satu server; belum ada object storage, job queue, atau observability.
