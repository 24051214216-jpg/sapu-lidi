# Auth Flow

## 1. Registrasi

1. `POST /auth/register` dengan data warga (nama, nomor HP, email, blok, nomor rumah,
   password, persetujuan syarat).
2. Backend menyimpan akun dengan status `AKTIF` tetapi `emailVerifiedAt` masih kosong,
   lalu mengirim OTP 6 digit ke email melalui Brevo SMTP.
3. Response memuat `emailMasked`, `purpose: "REGISTRATION"`, dan `expiresIn`.

Aturan OTP: berlaku 5 menit, maksimal 5 percobaan, dan jeda 60 detik sebelum meminta
ulang.

## 2. Verifikasi email

`POST /auth/otp/verify` dengan `{ noHp, purpose: "REGISTRATION", otp }`.

Response sukses memuat `accessToken` dan `user`, sehingga pengguna langsung masuk
dashboard tanpa login ulang. Email ditandai terverifikasi pada langkah ini.

Jika OTP salah atau kedaluwarsa, pengguna dapat meminta OTP baru lewat
`POST /auth/otp/request`.

## 3. Login

`POST /auth/login` dengan `{ noHp, password }`.

Syarat berhasil:

- Password cocok (bcrypt).
- Status akun `AKTIF` (bukan `PENDING`/`DITOLAK`).
- Email terdaftar dan sudah diverifikasi.

Response memuat `accessToken` (Bearer, berlaku 7 hari) dan data pengguna publik.

## 4. Lupa password

1. `POST /auth/otp/request` dengan `purpose: "RESET_PASSWORD"`.
2. `POST /auth/otp/verify` dengan `purpose: "RESET_PASSWORD"` → `resetToken`.
3. `POST /auth/password/reset` dengan `resetToken` dan password baru.

`resetToken` berlaku 10 menit dan hanya dapat dipakai sekali.

## 5. Sesi

- Frontend menyimpan `accessToken` dan profil di secure storage.
- Saat aplikasi dibuka, token yang ada dipakai untuk membuka dashboard; profil
  diperbarui dari `GET /auth/me`.
- Response 401 pada `/auth/me` menghapus sesi lokal dan mengembalikan pengguna ke
  onboarding.
- Backend belum menyediakan refresh token atau endpoint logout; logout hanya
  menghapus sesi lokal.
