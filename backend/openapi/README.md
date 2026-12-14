# Kontrak API SapuLidi

Dokumen ini menjelaskan API yang **sudah diimplementasikan** di backend.
Base URL pengembangan: `http://localhost:3000/api/v1`.

| File | Isi |
|---|---|
| `openapi/openapi.yaml` | Spesifikasi OpenAPI 3.0 untuk endpoint yang tersedia |
| `docs/endpoints-overview.md` | Ringkasan endpoint dan status |
| `docs/response-format.md` | Bentuk response sukses dan gagal |
| `docs/auth-flow.md` | Alur registrasi, login, OTP, dan reset password |
| `docs/error-codes.md` | Status HTTP dan artinya |
| `examples/` | Contoh request/response |

Folder `examples/<modul>` dan `openapi/paths/<modul>` untuk modul selain `auth`,
`cash`, dan `payments` masih berupa placeholder kosong. Modul tersebut belum punya
endpoint di backend; jangan menganggapnya tersedia.

## Aturan umum

- Semua response JSON: `{ "success": boolean, "message": string, "data"?: object }`
- Endpoint terproteksi memakai header `Authorization: Bearer <accessToken>`.
- Access token berlaku 7 hari dan belum memiliki mekanisme refresh.
- Request body dibatasi 10 kB.
- Nama field memakai camelCase, mengikuti tabel database (`noHp`, `blokRumah`, `emailVerified`).
- Tanggal memakai ISO 8601 (`2026-12-11T10:00:00.000Z`).
