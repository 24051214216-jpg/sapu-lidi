# Aset Demo

Folder ini menyimpan aset demo yang ikut Git, tetapi tidak disajikan langsung
oleh backend. Setelah database di-seed, salin aset ke storage privat:

```powershell
cd backend
npm run setup:demo-assets
```

Struktur folder mengikuti path relatif yang disimpan di database.
Contoh: seed `Payment` memakai `demo/bukti-transfer-november.jpg`, sehingga
berkas sumber ada di `payments/demo/bukti-transfer-november.jpg` dan disalin
ke `backend/storage/payments/demo/bukti-transfer-november.jpg`.

Foto selfie absensi demo (placeholder berlabel "FOTO SELFIE DEMO") ada di
`attendance/demo/selfie-kerja-bakti.jpg`. Skrip setup memasangnya ke berkas
`backend/storage/attendance/<fotoSelfie>` untuk setiap baris `Attendance`
demo yang belum memiliki berkas atau yang isinya masih sama dengan bukti
transfer; foto selfie asli yang isinya berbeda tidak ditimpa.

Semua berkas di sini adalah data fiktif untuk demonstrasi. Jangan menambahkan
data pribadi warga nyata.
