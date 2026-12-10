# Response Format

## Sukses

```json
{
  "success": true,
  "message": "Pesan singkat untuk pengguna.",
  "data": { }
}
```

`data` tidak selalu ada (misalnya pada reset password). Field di dalam `data`
mengikuti endpoint masing-masing.

## Gagal

```json
{
  "success": false,
  "message": "Penjelasan singkat penyebab kegagalan."
}
```

Untuk error 5xx, server tidak membocorkan detail internal; `message` menjadi
"Terjadi kesalahan pada server." dan detail hanya muncul di log server.

## Catatan field

- Semua nilai uang dikirim sebagai angka (number) dalam rupiah, bukan string.
- Semua waktu dikirim dalam ISO 8601 UTC.
- `null` digunakan bila data memang tidak ada (misalnya `tagihanAktif` ketika
  semua tagihan sudah lunas).
- Daftar kosong dikirim sebagai `[]`, bukan `null`.
