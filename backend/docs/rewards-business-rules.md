# SapuLidi Community Rewards — Business Rules

- **Status:** MVP Contribution & Badges diimplementasikan terbatas setelah instruksi eksplisit pemilik proyek.
- **Versi:** 1.4
- **Ruang lingkup:** Fase MVP — Contribution & Badges, termasuk katalog informatif hadiah dengan harga poin yang ditetapkan pemilik proyek (tanpa transaksi penukaran).
- **Dokumen terkait:** `AGENTS.md`, Bagian 5.6.
- **Catatan penting:** Verifikator MVP adalah Ketua RT. Cakupan kewenangan Koordinator untuk Rewards belum ditetapkan dan belum diberi akses verifikasi.

## 1. Tujuan

SapuLidi Community Rewards bertujuan mendorong partisipasi warga dalam kegiatan gotong royong fisik di lingkungan RT/RW dan memberi apresiasi yang transparan atas kontribusi yang benar-benar dilakukan.

Sistem ini bukan sistem pembayaran, bukan saldo uang, dan bukan pengganti administrasi keuangan RT/RW.

## 2. Kegiatan yang Memenuhi Syarat

Poin hanya diberikan untuk kontribusi tenaga fisik dalam kegiatan gotong royong/kerja bakti lingkungan yang ditandai sebagai kegiatan layak memperoleh poin.

Contoh kegiatan yang memenuhi syarat:

- Membersihkan lingkungan, selokan, atau fasilitas umum.
- Menyiapkan atau membongkar terop.
- Mengangkat atau memindahkan perlengkapan kegiatan warga.
- Pekerjaan fisik lain yang merupakan bagian dari gotong royong lingkungan.

Kegiatan berikut tidak memperoleh poin:

- Hadir sebagai tamu atau peserta biasa.
- Rapat dan sosialisasi.
- Koordinasi atau pekerjaan administrasi.
- Dukungan nonfisik/logistik yang tidak melibatkan kerja fisik gotong royong.
- Kegiatan lain yang tidak ditandai layak memperoleh poin.

Tidak ada pengali atau tambahan poin berdasarkan jenis tugas. Satu kegiatan layak yang telah diverifikasi bernilai tetap **2 poin**.

Setiap Event harus memiliki penanda kelayakan Rewards. Event rapat, sosialisasi, atau kegiatan non-gotong-royong tidak boleh otomatis menghasilkan pengajuan kontribusi. Kelayakan kegiatan harus ditentukan sebelum kegiatan berlangsung.

## 3. Kehadiran dan Verifikasi Kontribusi

1. Kehadiran pada Event yang layak dapat membuat pengajuan kontribusi secara otomatis.
2. Kehadiran saja tidak langsung memberikan poin.
3. Poin hanya diberikan setelah kontribusi fisik diverifikasi oleh Ketua RT atau Koordinator yang memiliki hak akses.
4. Sistem mencatat kegiatan, referensi Attendance, identitas verifikator, waktu verifikasi, dan hasil verifikasi sebagai jejak audit.
5. Penanda GPS mock pada Attendance tidak menjadi alasan pemeriksaan tambahan atau penolakan otomatis untuk Rewards.
6. Validasi Attendance lain yang sudah berlaku—termasuk periode kegiatan, geofence, dan pencegahan kehadiran ganda—tetap harus dihormati.

### 3.1 Penolakan dan koreksi

- Penolakan bersifat final untuk pengajuan yang terkait Attendance tersebut; pengajuan yang sama tidak dapat dikirim ulang.
- Jika terdapat kesalahan pencatatan setelah penolakan, hanya Ketua RT yang dapat melakukan koreksi melalui transaksi koreksi yang tercatat beserta alasan.
- Koreksi tidak boleh menghapus jejak keputusan awal atau membuat total poin menjadi negatif.

**Keputusan MVP:** verifikasi hanya oleh Ketua RT. Cakupan kewenangan Koordinator, misalnya apakah semua Koordinator dapat memverifikasi seluruh kegiatan atau hanya kegiatan tertentu, belum ditetapkan dan harus dikunci sebelum akses Koordinator ditambahkan.

## 4. Aturan Poin

- Setiap kontribusi pada satu kegiatan gotong royong yang layak dan telah diverifikasi memperoleh tepat **2 poin**.
- Poin merupakan skor kontribusi kumulatif seumur hidup (*lifetime*), permanen, dan tidak kedaluwarsa.
- Poin tidak dikurangi ketika warga menukarkan reward makanan pada fase penukaran.
- Poin hanya bertambah setelah verifikasi yang sah.
- Perubahan poin harus dapat ditelusuri melalui ledger atau mekanisme audit setara. Saldo tidak boleh diubah langsung tanpa catatan transaksi.

**Contoh:** lima kegiatan layak yang diverifikasi menghasilkan 10 poin. Jika warga menukarkan reward, total poin kontribusinya tetap 10. Setelah satu kontribusi berikutnya diverifikasi, totalnya menjadi 12.

## 5. Badge

Badge diberikan otomatis berdasarkan jumlah kontribusi pada kegiatan layak yang telah diverifikasi.

| Badge | Syarat |
|---|---:|
| Relawan Aktif | 5 kegiatan terverifikasi |
| Sahabat Lingkungan | 10 kegiatan terverifikasi |
| Pahlawan Gotong Royong | 20 kegiatan terverifikasi |
| Warga Konsisten | 3 kegiatan layak berturut-turut sesuai urutan jadwal; seluruhnya dihadiri dan diverifikasi |

Untuk **Warga Konsisten**, jika warga melewatkan satu kegiatan layak dalam urutan tersebut, streak direset.

Badge merupakan pencapaian, bukan saldo poin dan bukan alat penukaran. Setiap badge hanya diberikan satu kali per warga.

**Belum ditetapkan:** penanganan perubahan/pembatalan jadwal Event dan kontribusi yang dikoreksi terhadap perhitungan streak dan badge.

## 6. Visibilitas dan Privasi

### 6.1 Ringkasan komunitas

Hanya Ketua RT yang dapat melihat ringkasan warga lain yang berisi:

- Nama.
- Total poin kumulatif.
- Badge yang diperoleh.
- Jumlah kegiatan yang telah diverifikasi.

### 6.2 Rincian terbatas

Rincian ledger dan riwayat transaksi hanya dapat dilihat oleh:

- Pemilik akun.
- Pengurus yang memiliki otorisasi sesuai perannya.

Otorisasi wajib ditegakkan di backend, bukan hanya dengan menyembunyikan komponen UI. Jangan menampilkan data pribadi atau rincian kontribusi yang tidak diperlukan untuk ringkasan publik.

## 7. Bentuk Apresiasi dan Tahapan

### Fase MVP — Contribution & Badges

Ruang lingkup MVP:

1. Penanda Event yang layak memperoleh Rewards.
2. Pengajuan kontribusi dari Attendance pada Event yang layak.
3. Verifikasi atau penolakan oleh pihak berwenang.
4. Pencatatan ledger poin dan ringkasan poin kumulatif.
5. Riwayat kontribusi sesuai hak akses.
6. Pemberian dan tampilan badge.

MVP **tidak** mencakup katalog penukaran reward, voucher mitra, atau kampanye kolektif.

### Fase 2 — Reward makanan dari RT/RW

Reward yang direncanakan:

- Jajanan Sehat.
- Buah Segar.
- Paket Makanan Sehat.

Harga penukaran berikut ditetapkan oleh pemilik proyek dan ditampilkan pada katalog aplikasi:

| Hadiah | Harga penukaran |
|---|---:|
| Jajanan Sehat | 2 poin |
| Buah Segar | 4 poin |
| Paket Makanan Sehat | 8 poin |

Harga di atas adalah ambang poin untuk hak penukaran ketika mekanisme klaim nantinya diproses. Pada tahap katalog informatif ini tidak ada tombol penukaran, transaksi hadiah, atau pengurangan poin. Penukaran nantinya dicatat sebagai transaksi reward terpisah untuk mencegah klaim ganda dan menjaga audit, sesuai ketentuan poin permanen pada Bagian 4.

**Belum ditetapkan dan harus diputuskan sebelum klaim Fase 2 diproses:**

- Apakah hak penukaran dapat digunakan berulang kali dan bagaimana mencegah klaim ganda.
- Batas frekuensi penukaran per warga/per periode.
- Stok dan mekanisme reservasi stok.
- Sumber pendanaan.
- Pihak yang menyetujui penukaran.
- Status dan mekanisme pengambilan reward.

Jangan membuat batas atau mekanisme sendiri untuk hal yang belum ditetapkan tersebut.

### Fase 3 — Voucher mitra toko

Voucher diskon kebutuhan sehari-hari (misalnya minyak goreng atau beras) direncanakan berasal dari toko sembako/toko Madura mitra.

Harga/ambang poin voucher yang ditetapkan pemilik proyek:

| Voucher | Harga penukaran |
|---|---:|
| Voucher Diskon Sembako | 10 poin |
| Voucher Mitra | 12 poin |

Harga sudah ditetapkan, tetapi ketersediaan voucher tetap mengikuti realisasi kerja sama dengan toko/mitra. Pencantuman harga pada katalog bukan klaim bahwa mitra sudah tersedia. Pada tahap katalog informatif ini tidak ada penukaran yang diproses dan poin tidak dikurangi.

**Belum ditetapkan dan harus diputuskan sebelum Fase 3 diproses:**

- Daftar mitra.
- Jenis dan nilai diskon.
- Kuota voucher.
- Masa berlaku.
- Format dan keunikan kode voucher.
- Mekanisme validasi dan pencatatan penggunaan.
- Sumber pendanaan atau pihak yang menanggung diskon.

## 8. Prinsip Teknis untuk Tahap Implementasi

Ketentuan ini merupakan arahan desain, bukan persetujuan untuk langsung membuat schema atau kode.

- Audit Event dan Attendance aktual sebelum menentukan integrasi.
- Pengajuan kontribusi harus idempotent agar satu Attendance tidak menghasilkan pengajuan/poin ganda.
- Verifikasi dan pemberian poin harus konsisten secara transaksional.
- Catat identitas pelaku, waktu, alasan, dan referensi untuk keputusan verifikasi maupun koreksi.
- Gunakan ledger append-only atau mekanisme setara untuk menjaga audit trail.
- Jangan mengurangi poin ketika reward makanan ditukarkan.
- Jangan menyatukan voucher mitra dengan mekanisme penukaran poin.
- Tegakkan otorisasi pada backend.
- Jangan mengarang tabel, endpoint, role, UI, atau business logic sebelum audit repository dan database.

## 9. Keputusan yang Masih Terbuka

Daftar ini wajib diselesaikan sebelum bagian implementasi yang terkait dimulai.

| Area | Keputusan yang belum ditetapkan |
|---|---|
| Verifikasi | Cakupan kegiatan yang boleh diverifikasi setiap Koordinator (di luar MVP Ketua RT saja) |
| Event | Penanganan perubahan/pembatalan Event terhadap streak dan badge |
| Koreksi | Dampak koreksi setelah penolakan terhadap perhitungan badge/streak |
| Reward makanan | Batas frekuensi dan aturan klaim berulang |
| Reward makanan | Stok, pendanaan, persetujuan, dan pengambilan |
| Voucher mitra | Mitra, nilai diskon, kuota, masa berlaku, kode, validasi, pendanaan (harga poin sudah ditetapkan) |

AI Agent harus meminta keputusan spesifik jika salah satu hal di atas diperlukan untuk menyelesaikan pekerjaan. Jangan mengisi kekosongan dengan asumsi.

## 10. Gerbang Persetujuan Implementasi

Pembuatan atau pembaruan dokumen ini **bukan** izin untuk mengubah aplikasi.

Implementasi MVP baru boleh dimulai setelah pemilik proyek memberikan instruksi eksplisit, misalnya:

> Implementasikan MVP Rewards & Badges sesuai AGENTS.md dan backend/docs/rewards-business-rules.md.

Sebelum instruksi tersebut diberikan, AI Agent hanya boleh melakukan pekerjaan dokumentasi atau analisis yang secara eksplisit diminta. Jangan mengubah kode aplikasi, schema/database, API, maupun UI Rewards.

## 11. Kriteria Konsistensi Dokumen

Sebelum implementasi, pastikan:

- Aturan pada dokumen ini konsisten dengan `AGENTS.md` Bagian 5.6.
- Aturan lama yang memberi poin untuk kontribusi nonfisik tidak lagi dijadikan acuan.
- Poin bernilai 2 per kegiatan layak yang terverifikasi.
- Poin permanen dan tidak berkurang saat reward makanan ditukarkan.
- Voucher mitra merupakan bonus terpisah dan tidak menggunakan poin.
- Badge menggunakan kriteria pada Bagian 5.
- Semua keputusan yang belum ditetapkan tetap ditandai dan tidak ditebak.
- Gerbang persetujuan implementasi tetap berlaku.
