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

Semua berkas di sini adalah data fiktif untuk demonstrasi. Jangan menambahkan
data pribadi warga nyata.
