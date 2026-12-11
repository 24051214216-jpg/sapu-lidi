# Frontend SapuLidi

Aplikasi Flutter untuk warga RT/RW. Petunjuk menjalankan proyek ada di
`../README.md`.

## Perintah

```powershell
flutter pub get
flutter run -d chrome --web-port 5000
flutter analyze
flutter test
flutter build web --no-wasm-dry-run
```

`--no-wasm-dry-run` dipakai karena `flutter_secure_storage_web` belum mendukung
WebAssembly; build JavaScript biasa tetap berjalan normal.

Base URL API dapat diubah tanpa mengedit kode:

```powershell
flutter run -d chrome --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

## Struktur

```
lib/
├── main.dart           # SapuLidiApp + SplashPage (restore sesi)
├── core/               # tema, warna, Dio client, secure storage, konstanta API
└── features/
    ├── auth/           # login, registrasi, OTP, reset password, profil
    ├── home/           # dashboard, profil, navigasi utama
    ├── finance/        # kas RT, tagihan, riwayat pembayaran (terhubung API)
    ├── guest_book/     # buku tamu (terhubung API)
    ├── e_letter/       # E-Surat: form, riwayat, status (terhubung API)
    ├── onboarding/
    └── ...             # modul lain: UI ada, sebagian masih simulasi lokal
```

## Sesi

Access token dan profil disimpan di `flutter_secure_storage`. Saat aplikasi dibuka,
`SplashPage` memeriksa token: jika ada, pengguna langsung masuk dashboard; jika tidak,
pengguna diarahkan ke onboarding. Token kedaluwarsa (401) akan menghapus sesi dan
mengembalikan pengguna ke onboarding.

## Batasan

- Logout hanya menghapus sesi lokal karena backend belum menyediakan endpoint
  pencabutan token.
- Modul selain auth, finance, buku tamu, dan e-surat masih memakai data
  simulasi lokal.
