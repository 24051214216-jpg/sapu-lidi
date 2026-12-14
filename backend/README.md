# Backend SapuLidi

REST API Node.js + Express 5 + PostgreSQL (`pg`). Petunjuk lengkap ada di
`../README.md`.

## Perintah

```powershell
npm install
npm run dev      # nodemon
npm start        # node src/server.js
npm test         # node --test "tests/**/*.test.js"
npm run verify:demo          # cek backend + akun demo + endpoint
npm run setup:demo-assets    # salin aset demo ke storage privat
npm run demo:shift-event     # geser jendela event absensi demo
npm run demo:cleanup-test-data  # periksa/hapus sisa data uji E2E
```

## Struktur

```
src/
├── app.js              # express app, mount route
├── server.js           # bootstrap + cek koneksi database
├── config/             # env, cors, database pool, konstanta, storage upload
├── routes/v1/          # definisi endpoint
├── controllers/        # validasi request + response
├── services/           # aturan bisnis
├── repositories/       # query SQL parameterized
├── policies/           # kewenangan berbasis role
├── middlewares/        # auth, rate limit, upload
└── utils/              # AppError, jwt, hash, response helper
scripts/                # verify-demo, aset demo, operasi demo (di luar src/)
tests/                  # unit test Node.js
```

Modul yang sudah terhubung ke API: autentikasi, profil, keuangan (termasuk
verifikasi pembayaran dan PDF kas), buku tamu, e-surat (PDF + QR), inventaris,
SOS, agenda, absensi, berita, warta terkini dari kanal RSS media, notifikasi, dan
aspirasi. Modul admin belum memiliki UI/API. Agenda masih read-only.

## Storage privat

Foto selfie absensi, bukti transfer, dan PDF surat disimpan di `storage/`
dan tidak di-commit. Jalankan `npm run setup:demo-assets` setelah seed agar
bukti transfer demo tersedia. Path di database boleh memakai subfolder
(misalnya `demo/bukti-transfer-november.jpg`); resolver menolak path absolut
dan `..` agar tidak keluar dari direktori penyimpanan.

## Konfigurasi

Salin `.env.example` menjadi `.env`, lalu isi kredensial. Variabel wajib divalidasi
saat start; jika ada yang kosong, server menolak berjalan. `.env` tidak boleh
di-commit.

## Test

Test unit tidak memerlukan database. Jika menjalankan manual, `backend/.env` harus ada
karena konfigurasi dibaca saat modul di-import.
