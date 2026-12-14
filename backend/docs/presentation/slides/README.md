# Daftar Gambar untuk Laporan dan Presentasi

Folder ini menyimpan hasil ekspor gambar. Berkas sumber diagram ada di repository, sehingga
gambar dapat dibuat ulang kapan saja.

## Cara mengisi

| No | Nama berkas yang disarankan | Sumber | Cara membuat | Status |
|---|---|---|---|---|
| 1 | `arsitektur-sistem.png` | `backend/docs/03-develop/architecture/architecture-overview.md` Bagian 1 | Salin blok Mermaid ke <https://mermaid.live> → PNG | Belum |
| 2 | `arsitektur-komponen.png` | dokumen yang sama, Bagian 2 | Mermaid Live → PNG/SVG | Belum |
| 3 | `alur-verifikasi-rewards.png` | dokumen yang sama, Bagian 4.2 | Mermaid Live (sequence) → PNG | Belum |
| 4 | `deployment.png` | dokumen yang sama, Bagian 6 | Mermaid Live → PNG | Belum |
| 5 | `use-case-inti.png` | `backend/docs/02-define/diagrams/use-case-inti.puml` | <https://www.plantuml.com/plantuml/uml/> → PNG/SVG | Belum |
| 6 | `use-case-lengkap.png` | `backend/docs/02-define/diagrams/use-case-sapulidi.puml` | PlantUML → PNG | Belum |
| 7 | `erd-sapulidi.png` | `database/erd/sapulidi.dbml` | <https://dbdiagram.io> → Export PNG/SVG | Belum |
| 8 | `erd-rewards.png` | `database/erd/README.md` bagian Rewards | Mermaid Live (erDiagram) → PNG | Belum |
| 9 | `tangkapan-beranda.png` | Aplikasi berjalan (emulator/perangkat) | Tangkap layar | Belum |
| 10 | `tangkapan-absensi.png` | Aplikasi berjalan | Tangkap layar | Belum |
| 11 | `tangkapan-verifikasi.png` | Aplikasi berjalan (akun Ketua RT) | Tangkap layar | Belum |
| 12 | `tangkapan-rewards.png` | Aplikasi berjalan (profil + badge) | Tangkap layar | Belum |

## Aturan penamaan

- Gunakan huruf kecil dan tanda hubung: `alur-verifikasi-rewards.png`.
- Simpan versi SVG bila akan dicetak; PNG resolusi tinggi (±2000 px) untuk Word.
- Jangan memakai tangkapan layar yang menampilkan data warga nyata; gunakan data demo.
- Setelah gambar dibuat, perbarui kolom Status menjadi `Selesai` beserta tanggal.

## Keterangan gambar yang disarankan

| Gambar | Keterangan |
|---|---|
| Arsitektur sistem | "Arsitektur tiga lapis SapuLidi; klien Flutter hanya berkomunikasi dengan REST API, akses basis data terbatas pada lapisan server." |
| Alur verifikasi Rewards | "Alur absensi hingga pemberian dua poin; poin dicatat pada ledger append-only setelah verifikasi Ketua RT." |
| Use case inti | "Use case inti penelitian: absensi kerja bakti, pengajuan kontribusi, dan verifikasi oleh Ketua RT." |
| ERD | "ERD SapuLidi dengan 23 tabel domain dan 28 foreign key; tabel Rewards ditandai pada legenda." |
