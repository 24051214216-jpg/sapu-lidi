# Endpoint Overview

Base URL: `http://localhost:3000/api/v1`

## Autentikasi

| Method | Path | Body | Auth | Sukses |
|---|---|---|---|---|
| POST | `/auth/register` | `nama`, `noHp`, `email`, `blokRumah`, `noRumah`, `password`, `confirmPassword`, `agreeTerms` | - | 201, `data.emailMasked`, `purpose`, `expiresIn` |
| POST | `/auth/login` | `noHp`, `password` | - | 200, `data.accessToken`, `data.user` |
| POST | `/auth/otp/request` | `noHp`, `purpose` (`REGISTRATION`/`RESET_PASSWORD`) | - | 200, `data.expiresIn`, `data.emailMasked` |
| POST | `/auth/otp/verify` | `noHp`, `purpose`, `otp` | - | 200; `REGISTRATION` mengembalikan `accessToken` dan `user`, `RESET_PASSWORD` mengembalikan `resetToken` |
| POST | `/auth/password/reset` | `resetToken`, `newPassword` | - | 200 |
| GET | `/auth/me` | - | Bearer | 200, `data` berisi objek user langsung |

Catatan bisnis:

- Login hanya memakai nomor HP + password. **Tidak ada OTP setelah password.**
- OTP hanya untuk verifikasi email saat registrasi dan reset password.
- Setelah OTP registrasi diverifikasi, email ditandai terverifikasi dan akun
  berstatus `AKTIF` tanpa persetujuan RT.
- Login menolak akun tanpa email atau yang emailnya belum terverifikasi.

## Keuangan

| Method | Path | Auth | Keterangan |
|---|---|---|---|
| GET | `/finance/summary` | Bearer | Saldo kas RT, tagihan aktif, daftar tagihan, riwayat pembayaran warga |

Contoh response (diringkas):

```json
{
  "success": true,
  "message": "Ringkasan keuangan berhasil diambil.",
  "data": {
    "kas": { "saldo": 6905000, "totalMasuk": 8250000, "totalKeluar": 1345000 },
    "tagihanAktif": {
      "id": "31111111-1111-4111-8111-111111111103",
      "periode": "Desember 2026",
      "totalTagihan": 150000,
      "status": "BELUM_BAYAR",
      "statusLabel": "Belum dibayar"
    },
    "tagihan": [],
    "pembayaran": []
  }
}
```

## Buku Tamu

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| GET | `/guests` | - (query `status`, `limit` opsional) | Bearer | Warga: tamu miliknya. `KETUA_RT`/`KOORDINATOR`/`PETUGAS_KEAMANAN`: seluruh laporan. NIK selalu tersamarkan |
| POST | `/guests` | `namaTamu`, `nikTamu`, `hubungan`, `tglMulai`, `tglSelesai` | Bearer (WARGA) | Menyimpan laporan tamu baru, status awal `MENGINAP` |
| PATCH | `/guests/{id}/checkout` | - | Bearer | Pemilik atau petugas berwenang menandai kunjungan `SELESAI` |

Aturan validasi:

- `namaTamu` 3–100 karakter.
- `nikTamu` tepat 16 digit dan hanya disimpan di server; respons memakai
  `nikTamuMasked`.
- `hubungan` harus salah satu pilihan form (Keluarga, Teman, Pekerja,
  Tamu Bisnis, Lainnya).
- `tglSelesai` harus setelah `tglMulai`.
- Hanya peran `WARGA` yang boleh mencatat tamu. Kunjungan yang sudah `SELESAI`
  tidak dapat di-checkout ulang (409).

Contoh response (diringkas):

```json
{
  "success": true,
  "message": "Daftar tamu berhasil diambil.",
  "data": {
    "guests": [
      {
        "id": "1885cb22-bf92-47ac-9124-aa137075ccc2",
        "namaTamu": "Siti Rahmawati",
        "nikTamuMasked": "3174********0001",
        "hubungan": "Keluarga / Kerabat Kandung",
        "tglMulai": "2026-12-10",
        "tglSelesai": "2026-12-13",
        "status": "MENGINAP",
        "statusLabel": "Menginap",
        "isActive": true,
        "durasi": 3
      }
    ],
    "total": 1
  }
}
```

## E-Surat

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| GET | `/letters/types` | - | Bearer | Katalog 5 jenis surat yang tersedia pada form |
| GET | `/letters` | - (query `status`, `limit` opsional) | Bearer | Warga: pengajuan miliknya. `KETUA_RT`/`KOORDINATOR`: seluruh pengajuan |
| POST | `/letters` | `jenisSurat`, `keperluan` | Bearer (WARGA) | Menyimpan pengajuan baru, status awal `PENDING` |
| GET | `/letters/{id}` | - | Bearer | Detail untuk pemilik atau pengurus berwenang |
| PATCH | `/letters/{id}/status` | `status` | Bearer (KETUA_RT) | Mengubah status sesuai transisi yang diizinkan |

Aturan bisnis dan validasi:

- `jenisSurat` harus salah satu dari 5 kategori pada form. Katalog ini
  disimpan di backend dan sama dengan daftar pada halaman E-Surat.
- `keperluan` 10–500 karakter.
- Hanya peran `WARGA` yang dapat mengajukan surat.
- `KETUA_RT` dan `KOORDINATOR` dapat melihat seluruh pengajuan.
- Hanya `KETUA_RT` yang dapat mengubah status.
- Transisi: `PENDING` → `DIPROSES`/`SELESAI`/`DITOLAK`;
  `DIPROSES` → `SELESAI`/`DITOLAK`. `SELESAI` dan `DITOLAK` final.
- `kodePengajuan` hanya referensi tampilan (contoh `ES-91111111`), bukan
  nomor surat resmi.
- Tabel `public."Letter"` tidak memiliki kolom nomor surat, alasan penolakan,
  approval berjenjang, PDF, atau tanda tangan digital. Fitur tersebut tidak
  diklaim tersedia.

Contoh response (diringkas):

```json
{
  "success": true,
  "message": "Daftar pengajuan surat berhasil diambil.",
  "data": {
    "letters": [
      {
        "id": "91111111-1111-4111-8111-111111111102",
        "kodePengajuan": "ES-91111111",
        "jenisSurat": "Surat Pengantar RT",
        "keperluan": "Untuk administrasi sekolah anak.",
        "status": "PENDING",
        "statusLabel": "Menunggu Verifikasi",
        "isFinal": false,
        "namaPemohon": "Budi Santoso (Demo)",
        "blokRumah": "A",
        "noRumah": "1",
        "createdAt": "2026-12-09T08:00:00.000Z"
      }
    ],
    "total": 1
  }
}
```

## Inventaris

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| GET | `/inventory/assets` | - (query `kategori`, `limit` opsional) | Bearer | Katalog aset aktif; warga melihat info dan ketersediaan |
| GET | `/inventory/assets/{id}` | - | Bearer | Detail satu aset; 404 jika tidak ada |
| GET | `/loans` | - (query `status`, `limit` opsional) | Bearer | Warga: permohonan miliknya. `KETUA_RT`/`KOORDINATOR`: seluruh permohonan |
| POST | `/loans` | `assetId`, `jumlahPinjam`, `tanggalMulai`, `tanggalSelesai` | Bearer (WARGA) | Menyimpan pengajuan baru, status awal `DIAJUKAN` |
| PATCH | `/loans/{id}/status` | `status` | Bearer (KETUA_RT) | Mengubah status sesuai transisi yang diizinkan |

Aturan bisnis dan validasi:

- `assetId` harus UUID; `jumlahPinjak` harus bilangan bulat >= 1 dan
  harus tidak lebih besar dari stok tersedia (409 bila melebihi).
- Tanggal (`tanggalMulai`, `tanggalSelesai`) format `YYYY-MM-DD`; durasi
  maksimal 3 hari; tanggal mulai tidak boleh di masa lalu.
- Status yang diizinkan: `DIAJUKAN`, `DISETUJUI`, `DITOLAK`,
  `DIKEMBALIKAN` (sesuai `public."AssetLoan".status`).
- Transisi: `DIAJUKAN` -> `DISETUJUI`/`DITOLAK`; `DISETUJUI` -> `DIKEMBALIKAN`;
  `DITOLAK` dan `DIKEMBALIKAN` bersifat final.
- Persetujuan (`DISETUJUI`) mengurangi `Asset.stokTersedia` secara
  atomik; pengembalian (`DIKEMBALIKAN`) mengembalikannya. Tolak
  (`DITOLAK`) tidak mengubah stok.
- Hanya `KETUA_RT` yang dapat mengubah status. Hanya `WARGA` yang
  dapat mengajukan peminjaman.
- Tidak ada kolom lokasi, keterangan tambahan, denda, atau alur persetujuan
  berjenjang di skema; fitur tersebut tidak diklaim tersedia.

## SOS / Emergency

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| GET | `/emergencies` | - (query `status`, `limit` opsional) | Bearer | Warga: laporan miliknya. `KETUA_RT`/`KOORDINATOR`/`PETUGAS_KEAMANAN`: seluruh laporan |
| POST | `/emergencies` | `kategori`, `latitude`, `longitude` | Bearer (WARGA) | Menyimpan laporan baru, status awal `MENUNGGU`. Rate limit 5/menit/IP |
| PATCH | `/emergencies/{id}/status` | `status` | Bearer (KETUA_RT/PETUGAS_KEAMANAN) | Mengubah status sesuai transisi yang diizinkan |

Aturan bisnis dan validasi:

- `kategori` harus salah satu pilihan form SOS: `Pos Ronda`,
  `Damkar & Warga`, `Ambulans RW`, `Tim Reaksi Bencana`.
- `latitude` dan `longitude` wajib berupa angka finite dalam rentang
  -90..90 dan -180..180. Aplikasi mengambil koordinat dari GPS perangkat
  (plugin geolocator) atau input manual pengguna; koordinat palsu/default
  tidak pernah dikirim.
- Hanya `WARGA` yang dapat mengirim laporan. Warga hanya melihat
  laporannya sendiri.
- `KETUA_RT` dan `PETUGAS_KEAMANAN` dapat melihat seluruh laporan dan
  mengubah status. `KOORDINATOR` hanya memantau (tidak dapat mengubah
  status). Peran lain hanya melihat laporannya sendiri bila ada.
- Transisi: `MENUNGGU` -> `DIPROSES`; `DIPROSES` -> `SELESAI`.
  `SELESAI` bersifat final. Transisi lain atau status yang sama -> 409.
- `updatedAt` pada respons menunjukkan waktu perubahan status terakhir.
- **Batasan jujur:** belum ada push notification, WhatsApp, atau SMS.
  Tersimpan di server berarti laporan tercatat dan dapat dilihat petugas
  pada dashboard; bukan jaminan petugas telah menerima/menanggapi secara
  real-time.
- Tabel `public."SosRequest"` hanya menyimpan `kategori`, `latitude`,
  `longitude`, `status`, `userId`, dan timestamp. Tidak ada kolom
  deskripsi, lampiran, petugas penanggung jawab, riwayat tindakan,
  atau status batal; fitur tersebut tidak diklaim tersedia.

Contoh response (diringkas):

```json
{
  "success": true,
  "message": "Laporan SOS berhasil disimpan.",
  "data": {
    "sosRequest": {
      "id": "91111111-1111-4111-8111-111111111901",
      "kategori": "Pos Ronda",
      "latitude": -7.335,
      "longitude": 112.74,
      "status": "MENUNGGU",
      "statusLabel": "Menunggu",
      "isFinal": false,
      "namaPelapor": "Budi Santoso (Demo)",
      "blokRumah": "A",
      "noRumah": "1",
      "createdAt": "2026-12-12T08:00:00.000Z",
      "updatedAt": "2026-12-12T08:00:00.000Z"
    }
  }
}
```

## Agenda / Kegiatan

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| GET | `/events` | - (query `status`, `attendanceOpen`, `limit` opsional) | Bearer | Daftar kegiatan aktif; status diturunkan dari jadwal |
| GET | `/events/{id}` | - | Bearer | Detail satu kegiatan; 404 jika tidak ada/terhapus |

Aturan bisnis dan validasi:

- Tahap ini **read-only**. Belum ada endpoint membuat/mengubah/menghapus
  kegiatan.
- Semua peran terdaftar yang terautentikasi dapat membaca agenda.
- Tabel `public."Event"` tidak memiliki kolom status. Status respons
  diturunkan dari waktu server: sebelum `"mulaiAt"` = `AKAN_DATANG`,
  selama rentang `"mulaiAt"`–`"selesaiAt"` = `BERLANGSUNG`, setelahnya
  = `SELESAI`.
- `attendanceOpen=true` hanya mengembalikan kegiatan yang sedang
  berlangsung **dan** memiliki `latitude`/`longitude`. Kolom koordinat
  kegiatan bersifat nullable; bila kosong, absensi untuk kegiatan itu
  tidak dapat dibuka.
- Kegiatan yang soft-deleted (`"deletedAt"` terisi) tidak tampil dan
  detailnya mengembalikan 404.
- Urutan daftar: kegiatan yang akan datang/berlangsung dulu (urut
  `"mulaiAt"`), lalu kegiatan selesai.

Contoh response (diringkas):

```json
{
  "success": true,
  "message": "Daftar kegiatan berhasil diambil.",
  "data": {
    "events": [
      {
        "id": "51111111-1111-4111-8111-111111111104",
        "judul": "Kerja Bakti Hari Ini (Demo)",
        "lokasi": "Lapangan RT 05",
        "mulaiAt": "2026-12-12T07:00:00.000Z",
        "selesaiAt": "2026-12-12T12:00:00.000Z",
        "latitude": -6.1944,
        "longitude": 106.8229,
        "hasLocation": true,
        "status": "BERLANGSUNG",
        "statusLabel": "Berlangsung",
        "isAttendanceOpen": true
      }
    ],
    "total": 1
  }
}
```

## Absensi

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| GET | `/attendances` | - (query `eventId`, `limit` opsional) | Bearer | Warga: absensi miliknya. `KETUA_RT`/`KOORDINATOR`/`PETUGAS_KEAMANAN`: seluruh absensi |
| POST | `/attendances` | multipart: `eventId`, `latitude`, `longitude`, `isMocked`, berkas `foto` | Bearer (WARGA) | Mencatat absensi + foto selfie pada private storage |
| GET | `/attendances/{id}/photo` | - | Bearer (pemilik/petugas) | Mengambil foto selfie (satu-satunya jalur penyajian foto) |

Aturan bisnis dan validasi:

- Hanya `WARGA` yang dapat mengirim absensi; satu absensi per warga per
  kegiatan (duplikat → 409).
- Kegiatan harus sedang berlangsung (menurut waktu server) dan memiliki
  `latitude`/`longitude`. Kegiatan tanpa koordinat → 409.
- Jarak Haversine dari koordinat perangkat ke titik kegiatan wajib
  maksimal **100 meter**; di luar radius → **403**. Pengujian mencakup
  titik di dalam radius, tepat 100 meter, dan di luar radius.
- Foto wajib JPEG/WebP maksimal 5 MB. MIME dan **magic bytes**
  divalidasi di server; berkas yang gagal validasi (termasuk dari
  penolakan geofence/duplikat/database) dihapus dari storage. Foto
  disimpan dengan nama acak (`crypto.randomUUID`) pada direktori privat
  (`ATTENDANCE_UPLOAD_DIR`, default `<backend>/storage/attendance`);
  database hanya menyimpan **path relatif** pada `fotoSelfie` — tidak
  ada base64 dan tidak ada `express.static` publik.
- `waktuAbsen` selalu berasal dari server (`CURRENT_TIMESTAMP`).
- `isMocked` dicatat apa adanya dari `Position.isMocked` perangkat dan
  **tidak** otomatis menolak absensi; daftar absensi menampilkan
  indikator peringatan mock GPS kepada petugas. Di Flutter Web deteksi
  mock GPS tidak dapat diandalkan: `isMocked=false` di web tidak berarti
  lokasi pasti asli, dan di desktop Chrome pemilih kamera dapat
  menampilkan pilihan berkas (foto terpilih belum tentu selfie langsung
  dari kamera).
- Foto hanya dapat dibuka pemilik absensi atau
  `KETUA_RT`/`KOORDINATOR`/`PETUGAS_KEAMANAN` melalui
  `GET /attendances/{id}/photo` dengan header `Cache-Control: private`.
- Android memerlukan izin `CAMERA`, `ACCESS_FINE_LOCATION`, dan
  `ACCESS_COARSE_LOCATION` (tanpa background location).

Contoh field multipart:

```text
eventId=51111111-1111-4111-8111-111111111104
latitude=-6.194400
longitude=106.822900
isMocked=false
foto=<berkas JPEG/WebP>
```

## Berita

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| GET | `/news` | - (query `kategori`, `cakupan`, `q`, `status`, `limit` opsional) | Bearer | Warga: hanya TERBIT. Pengurus (`KETUA_RT`/`KOORDINATOR`): semua status, dapat difilter |
| GET | `/news/{id}` | - | Bearer | Detail; yang belum terbit hanya untuk pengurus (lainnya 404) |
| POST | `/news` | `judul`, `konten`, `kategori`, `gambarUrl` opsional | Bearer | Pengurus langsung TERBIT; warga berstatus MENUNGGU |
| PUT | `/news/{id}` | `judul`/`konten`/`kategori`/`gambarUrl` opsional | Bearer | Pengurus semua; penulis hanya kabarnya yang MENUNGGU |
| PATCH | `/news/{id}/status` | `status` | Bearer (KETUA_RT/KOORDINATOR) | `MENUNGGU`→`TERBIT`/`DITOLAK`; `TERBIT`→`DITOLAK`; `DITOLAK` final |
| DELETE | `/news/{id}` | - | Bearer | Soft-delete: pengurus semua; penulis hanya kabarnya yang MENUNGGU |

Aturan bisnis dan validasi:

- Migration `20261212_add_news_status.sql` menambah kolom `status`
  (default `TERBIT` agar berita lama tetap tampil) dan indeks
  `(status, createdAt)`.
- `kategori` harus salah satu nilai kanonis: Pengumuman, Keamanan,
  Lingkungan, Kerja Bakti, Kabar Duka, Syukuran & Hajatan,
  Barang Hilang / Ditemukan, Kabar Umum.
- Cakupan tab: `internal` = Pengumuman + Keamanan; `lingkungan` =
  kategori lainnya. Pemetaan ini dinyatakan eksplisit di backend, bukan tebakan UI.
- Pencarian `q` mencocokkan judul dan konten (ILIKE).
- Judul 5–200 karakter; konten 10–5000 karakter.
- Penghapusan bersifat lunak (`deletedAt`); berita terhapus tidak tampil dan detailnya 404.

## Notifikasi

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| GET | `/notifications` | - (query `unreadOnly`, `limit`, `offset` opsional) | Bearer | Notifikasi milik pengguna yang sedang login (`total` + `unreadCount` dari server) |
| GET | `/notifications/unread-count` | - | Bearer | Jumlah notifikasi belum dibaca |
| PATCH | `/notifications/read-all` | - | Bearer | Menandai seluruh notifikasi telah dibaca |
| PATCH | `/notifications/{id}/read` | - | Bearer | Menandai satu notifikasi telah dibaca (milik lain → 404) |

Aturan bisnis dan validasi:

- Isolasi data ditegakkan di server berdasarkan `userId` dari token;
  pengguna tidak dapat melihat atau mengubah notifikasi pengguna lain.
- Tabel `public."Notification"` sudah mencukupi (`judul`, `pesan`,
  `isRead`, `createdAt`) sehingga tidak ada migration.
- Tidak ada kolom referensi tujuan, sehingga ketukan pada notifikasi
  hanya menandai telah dibaca — navigasi tujuan belum tersedia dan
  tidak dikarang.
- Belum ada push notification eksternal; pembuatan notifikasi untuk
  modul lain menggunakan fungsi internal `createNotification` pada
  service (belum terekspos sebagai endpoint tulis).

## Aspirasi

Migration `20261212_create_aspirations.sql` membuat tabel
`Aspiration`, `AspirationSupport`, `AspirationComment`, dan
`AspirationStatusHistory` (snapshot skema dan seed demo diperbarui).

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| GET | `/aspirations` | - (query `kategori`, `status`, `q`, `mineOnly`, `limit`, `offset` opsional) | Bearer | Daftar aspirasi + statistik (`counts`) dari server |
| POST | `/aspirations` | `judul`, `isi`, `kategori`, `gambarUrl`/`gambarCaption` opsional | Bearer (WARGA) | Pengajuan baru berstatus `DIAJUKAN` |
| GET | `/aspirations/{id}` | - | Bearer | Detail + komentar |
| PUT | `/aspirations/{id}` | `judul`/`isi`/`kategori`/`gambarUrl`/`gambarCaption` opsional | Bearer | Ketua RT semua; penulis hanya miliknya yang `DIAJUKAN` |
| DELETE | `/aspirations/{id}` | - | Bearer | Arsip lunak sesuai kewenangan yang sama |
| POST | `/aspirations/{id}/support` | - | Bearer | Dukung sekali per pengguna (ganda → 409) |
| DELETE | `/aspirations/{id}/support` | - | Bearer | Batalkan dukungan sendiri (idempoten) |
| POST | `/aspirations/{id}/comments` | `isi` | Bearer | Komentar; aspirasi `DITOLAK` tidak dapat dikomentari (409) |
| GET | `/aspirations/{id}/history` | - | Bearer | Jejak perubahan status |
| PATCH | `/aspirations/{id}/status` | `status`, `alasan`/`tanggapan` opsional | Bearer (KETUA_RT) | Transisi dengan jejak status dalam satu transaksi |

Aturan bisnis dan validasi:

- Hanya `WARGA` yang dapat mengajukan. Status awal selalu `DIAJUKAN`.
- Judul 5–150 karakter; isi 10–2000 karakter; kategori salah satu dari
  Fasilitas Umum, Kebersihan, Keamanan, Sosial.
- Transisi status: `DIAJUKAN` → `DIPROSES`/`DITOLAK`;
  `DIPROSES` → `SELESAI`/`DITOLAK`; `SELESAI` dan `DITOLAK` final.
  Setiap perubahan dicatat di `AspirationStatusHistory` bersama
  identitas petugas, alasan, dan tanggapan resmi (bila diisi).
- Dukungan dijamin unik per pengguna per aspirasi oleh constraint
  database; duplikat menghasilkan 409.
- Ambang visibilitas musyawarah pada UI mengikuti aturan lama yang
  tertulis di halaman (100 dukungan), kini dihitung dari jumlah
  dukungan nyata dari server.

## Keuangan — pembayaran, verifikasi, dan laporan kas

Tanpa migration baru: tabel `Invoice`, `Payment`, dan `CashLedger`
yang sudah ada dipakai apa adanya (`Payment.buktiTransfer` menyimpan
nama berkas bukti di `backend/storage/payments/`, terverifikasi dari
magic bytes JPEG/PNG/WebP, maks 5 MB).

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| POST | `/finance/payments` | multipart: `invoiceId`, `jumlah`, berkas `bukti` | Bearer (WARGA) | Pembayaran lunas atas tagihan; tagihan → `MENUNGGU_VERIFIKASI` |
| GET | `/finance/payments/pending` | - | Bearer (KETUA_RT/KOORDINATOR) | Antrean verifikasi pengurus |
| GET | `/finance/payments/{id}/proof` | - | Bearer | Berkas bukti untuk pemilik/pengurus |
| PATCH | `/finance/payments/{id}/verify` | `status`: `DITERIMA`/`DITOLAK` | Bearer (KETUA_RT/KOORDINATOR) | Terima: tagihan `LUNAS` + mutasi kas `MASUK`; Tolak: pembayaran `DITOLAK`, tagihan kembali `BELUM_BAYAR` |
| GET | `/finance/cash-report.pdf` | - | Bearer | PDF laporan kas dari data server (pdfkit) |
| GET | `/finance/contacts` | - | Bearer | Kontak pengurus keuangan (Ketua RT/Koordinator) dari tabel User |

Aturan:

- Jumlah pembayaran harus sama dengan total tagihan; pembayaran
  sebagian belum didukung agar status tagihan selalu jelas.
- Tagihan yang sudah `MENUNGGU_VERIFIKASI` atau `LUNAS` tidak dapat
  diajukan pembayaran baru (409).
- Pembuatan pembayaran, perubahan status tagihan, keputusan
  verifikasi, dan pencatatan kas berjalan dalam satu transaksi.
- Tidak ada peran BENDAHARA khusus; Ketua RT dan Koordinator yang
  memverifikasi (mengikuti pola pengelola berita).
- Bukti transfer tidak disajikan sebagai berkas statis publik.

## E-Surat — dokumen PDF resmi dan bukti pengajuan

Tanpa migration baru: kolom `Letter.qrToken` dan `Letter.filePdf`
yang sudah ada kini digunakan. PDF resmi dibuat server (pdfkit +
qrcode) dan disimpan privat di `backend/storage/letters/`.

| Method | Path | Auth | Keterangan |
|---|---|---|---|
| PATCH | `/letters/{id}/status` | Bearer (KETUA_RT) | Status `SELESAI` sekaligus menerbitkan PDF resmi + token QR |
| GET | `/letters/{id}/pdf` | Bearer | PDF surat resmi + QR; 409 bila belum disetujui |
| GET | `/letters/{id}/receipt.pdf` | Bearer | PDF bukti pengajuan untuk status apa pun |
| GET | `/letters/verify/{token}` | Bearer | Ringkasan surat untuk verifikasi QR |

`GET /letters` kini menyertakan `hasOfficialPdf` dan `qrToken`
(hanya terisi setelah disetujui).

## Profil dan kontak darurat

| Method | Path | Body | Auth | Keterangan |
|---|---|---|---|---|
| PATCH | `/auth/me` | `nama` (3–100 karakter) | Bearer | Hanya nama tampilan yang berubah |
| GET | `/emergencies/contacts` | - | Bearer | Petugas keamanan, Ketua RT, Koordinator aktif dari tabel User |

## Health

| Method | Path | Auth | Keterangan |
|---|---|---|---|
| GET | `/api/health` | - | Status server, versi, timestamp |

Endpoint modul lain (admin)
**belum tersedia**.
