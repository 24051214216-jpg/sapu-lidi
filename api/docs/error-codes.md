# Error Codes

Semua error memakai bentuk `{ "success": false, "message": "..." }`.

| Status | Arti | Contoh penyebab |
|---|---|---|
| 400 | Permintaan tidak valid | Field wajib kosong, format OTP salah, OTP tidak ditemukan |
| 401 | Tidak terautentikasi | Token tidak ada, tidak valid, atau kedaluwarsa; nomor HP/password salah; reset token tidak berlaku |
| 403 | Ditolak | Akun tidak aktif, email belum diverifikasi, origin CORS tidak diizinkan |
| 404 | Tidak ditemukan | Endpoint tidak dikenal; akun tidak ditemukan pada reset password |
| 409 | Konflik | Nomor HP sudah terdaftar, email sudah diverifikasi, OTP diminta terlalu cepat |
| 429 | Terlalu banyak permintaan | Rate limit auth/OTP terlampaui |
| 500 | Kesalahan server | Bug internal atau konfigurasi tidak lengkap |
| 502 | Kegagalan layanan eksternal | Pengiriman email Brevo gagal |

Rate limit yang berlaku:

- Login/registrasi: dibatasi per IP.
- Permintaan OTP: dibatasi per nomor HP dan IP.
- Verifikasi OTP: dibatasi untuk mencegah brute force.

Pesan error sengaja dibuat umum pada login ("Nomor HP atau password salah") agar tidak
membocorkan apakah nomor terdaftar.
