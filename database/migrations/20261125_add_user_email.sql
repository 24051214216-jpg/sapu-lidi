-- Jalankan satu kali pada database SapuLidi.
-- Email nullable agar akun lama tetap dapat dibaca; registrasi baru diwajibkan mengisi email.
ALTER TABLE public."User"
  ADD COLUMN IF NOT EXISTS email TEXT;

-- Menjamin email unik tanpa membedakan huruf besar/kecil.
CREATE UNIQUE INDEX IF NOT EXISTS "User_email_lower_unique_idx"
  ON public."User" (LOWER(BTRIM(email)))
  WHERE email IS NOT NULL AND BTRIM(email) <> '';

-- Akun lama harus diisi email valid sebelum login OTP/reset password dapat digunakan.
