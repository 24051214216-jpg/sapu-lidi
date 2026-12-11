# Backend SapuLidi

REST API Node.js + Express 5 + PostgreSQL (`pg`). Petunjuk lengkap ada di
`../README.md`.

## Perintah

```powershell
npm install
npm run dev      # nodemon
npm start        # node src/server.js
npm test         # node --test "tests/**/*.test.js"
npm run verify:demo  # cek kesehatan backend + akun demo + endpoint
```

## Struktur

```
src/
├── app.js              # express app, mount route
├── server.js           # bootstrap + cek koneksi database
├── config/             # env, cors, database pool, konstanta
├── routes/v1/          # definisi endpoint
├── controllers/        # validasi request + response
├── services/           # aturan bisnis
├── repositories/       # query SQL parameterized
├── middlewares/        # auth, rate limit
└── utils/              # AppError, jwt, hash, response helper
```

Hanya modul yang benar-benar dipakai yang terisi: autentikasi, keuangan
read-only, buku tamu, dan e-surat. File route/service lain masih kosong sebagai
placeholder modul berikutnya.

## Konfigurasi

Salin `.env.example` menjadi `.env`, lalu isi kredensial. Variabel wajib divalidasi
saat start; jika ada yang kosong, server menolak berjalan. `.env` tidak boleh
di-commit.

## Test

Test unit tidak memerlukan database. Jika menjalankan manual, `backend/.env` harus ada
karena konfigurasi dibaca saat modul di-import.
