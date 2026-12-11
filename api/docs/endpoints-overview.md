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

## Health

| Method | Path | Auth | Keterangan |
|---|---|---|---|
| GET | `/api/health` | - | Status server, versi, timestamp |

Endpoint modul lain (surat, inventaris, absensi, agenda, berita, SOS,
notifikasi, admin) **belum tersedia**.
