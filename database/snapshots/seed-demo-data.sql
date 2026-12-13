-- ============================================================================
-- SapuLidi - Data demo untuk database pengembangan
--
-- Jalankan SETELAH database/snapshots/schema.sql pada database kosong:
--   psql -d sapulidi_db -f database/snapshots/seed-demo-data.sql
--
-- Isi file ini HANYA data fiktif untuk demonstrasi. Jangan menjalankannya pada
-- database produksi atau database yang sudah berisi data warga nyata.
--
-- Akun demo (dibuat oleh file ini):
--   Nomor HP : 081200000001
--   Password : DemoSapuLidi2026!
--   Email    : warga.demo@example.com (sudah terverifikasi, bukan kotak masuk nyata)
--
-- Semua INSERT memakai UUID tetap dan ON CONFLICT DO NOTHING agar aman
-- dijalankan ulang tanpa menggandakan data.
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. Akun warga demo
-- Password di-hash dengan bcrypt (cost 12) dari 'DemoSapuLidi2026!'.
-- emailVerifiedAt diisi karena akun demo tidak melewati OTP email.
-- ----------------------------------------------------------------------------
INSERT INTO public."User" (
  id, nama, "noHp", email, password, role, status,
  "blokRumah", "noRumah", rt, rw, "emailVerifiedAt", "createdAt", "updatedAt"
)
VALUES (
  '11111111-1111-4111-8111-111111111111',
  'Budi Santoso (Demo)',
  '081200000001',
  'warga.demo@example.com',
  '$2b$12$awWT.rplC.e8OrmNUyAbfuWJbQVAOKj1CMvTfIoTrZg6H7GjiM7Q6',
  'WARGA',
  'AKTIF',
  'A',
  '1',
  '05',
  '08',
  NOW(),
  NOW() - INTERVAL '90 days',
  NOW()
)
ON CONFLICT DO NOTHING;

-- Akun demo pengurus/petugas (password sama dengan akun demo warga).
-- Dipakai untuk mendemonstrasikan alur status SOS dan peminjaman.
INSERT INTO public."User" (
  id, nama, "noHp", email, password, role, status,
  "blokRumah", "noRumah", rt, rw, "emailVerifiedAt", "createdAt", "updatedAt"
)
VALUES
  (
    '11111111-1111-4111-8111-111111111112',
    'Ketua RT (Demo)',
    '081200000010',
    'ketua.demo@example.com',
    '$2b$12$awWT.rplC.e8OrmNUyAbfuWJbQVAOKj1CMvTfIoTrZg6H7GjiM7Q6',
    'KETUA_RT',
    'AKTIF',
    'A',
    '2',
    '05',
    '08',
    NOW(),
    NOW() - INTERVAL '90 days',
    NOW()
  ),
  (
    '11111111-1111-4111-8111-111111111113',
    'Petugas Keamanan (Demo)',
    '081200000011',
    'petugas.demo@example.com',
    '$2b$12$awWT.rplC.e8OrmNUyAbfuWJbQVAOKj1CMvTfIoTrZg6H7GjiM7Q6',
    'PETUGAS_KEAMANAN',
    'AKTIF',
    'A',
    '3',
    '05',
    '08',
    NOW(),
    NOW() - INTERVAL '90 days',
    NOW()
  ),
  (
    '11111111-1111-4111-8111-111111111114',
    'Koordinator (Demo)',
    '081200000012',
    'koordinator.demo@example.com',
    '$2b$12$awWT.rplC.e8OrmNUyAbfuWJbQVAOKj1CMvTfIoTrZg6H7GjiM7Q6',
    'KOORDINATOR',
    'AKTIF',
    'A',
    '4',
    '05',
    '08',
    NOW(),
    NOW() - INTERVAL '90 days',
    NOW()
  )
ON CONFLICT DO NOTHING;

-- ----------------------------------------------------------------------------
-- 2. Kas RT (CashLedger)
-- tipe: MASUK untuk penerimaan, KELUAR untuk pengeluaran.
-- ----------------------------------------------------------------------------
INSERT INTO public."CashLedger" (id, tanggal, tipe, jumlah, keterangan, "createdAt")
VALUES
  ('21111111-1111-4111-8111-111111111101', NOW() - INTERVAL '80 days', 'MASUK',  4500000.00, 'Saldo awal kas RT', NOW()),
  ('21111111-1111-4111-8111-111111111102', NOW() - INTERVAL '60 days', 'MASUK',  1950000.00, 'Iuran kebersihan bulan lalu', NOW()),
  ('21111111-1111-4111-8111-111111111103', NOW() - INTERVAL '45 days', 'KELUAR',  650000.00, 'Honor petugas sampah', NOW()),
  ('21111111-1111-4111-8111-111111111104', NOW() - INTERVAL '30 days', 'MASUK',  1800000.00, 'Iuran keamanan bulan ini', NOW()),
  ('21111111-1111-4111-8111-111111111105', NOW() - INTERVAL '21 days', 'KELUAR',  420000.00, 'Perbaikan lampu jalan gang 2', NOW()),
  ('21111111-1111-4111-8111-111111111106', NOW() - INTERVAL '7 days',  'KELUAR',  275000.00, 'Konsumsi rapat warga', NOW())
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 3. Tagihan iuran (Invoice) milik akun demo
-- status: BELUM_BAYAR, MENUNGGU_VERIFIKASI, LUNAS
-- ----------------------------------------------------------------------------
INSERT INTO public."Invoice" (
  id, "userId", bulan, tahun, "totalTagihan", status, "createdAt", "updatedAt"
)
VALUES
  ('31111111-1111-4111-8111-111111111101', '11111111-1111-4111-8111-111111111111', 10, 2026, 150000.00, 'LUNAS',               NOW() - INTERVAL '60 days', NOW() - INTERVAL '58 days'),
  ('31111111-1111-4111-8111-111111111102', '11111111-1111-4111-8111-111111111111', 11, 2026, 150000.00, 'MENUNGGU_VERIFIKASI', NOW() - INTERVAL '30 days', NOW() - INTERVAL '3 days'),
  ('31111111-1111-4111-8111-111111111103', '11111111-1111-4111-8111-111111111111', 12, 2026, 150000.00, 'BELUM_BAYAR',         NOW() - INTERVAL '2 days',  NOW() - INTERVAL '2 days')
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 4. Pembayaran iuran (Payment)
-- status: PENDING atau DITERIMA
-- ----------------------------------------------------------------------------
INSERT INTO public."Payment" (
  id, "invoiceId", "userId", jumlah, "buktiTransfer", status, "createdAt"
)
VALUES (
  '41111111-1111-4111-8111-111111111101',
  '31111111-1111-4111-8111-111111111102',
  '11111111-1111-4111-8111-111111111111',
  150000.00,
  'demo/bukti-transfer-november.jpg',
  'PENDING',
  NOW() - INTERVAL '3 days'
)
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 5. Agenda kegiatan (Event)
-- ----------------------------------------------------------------------------
INSERT INTO public."Event" (
  id, judul, deskripsi, lokasi, "mulaiAt", "selesaiAt", latitude, longitude,
  "rewardsEligible", "createdAt", "updatedAt"
)
VALUES
  (
    '51111111-1111-4111-8111-111111111101',
    'Kerja Bakti Bulan Lalu',
    'Membersihkan saluran air dan area taman bersama warga RT 05.',
    'Lapangan RT 05',
    NOW() - INTERVAL '30 days',
    NOW() - INTERVAL '30 days' + INTERVAL '3 hours',
    -6.1944000, 106.8229000,
    true, NOW(), NOW()
  ),
  (
    '51111111-1111-4111-8111-111111111102',
    'Rapat Evaluasi Keamanan',
    'Evaluasi jadwal ronda dan penambahan CCTV di gerbang timur.',
    'Balai RW 08',
    NOW() + INTERVAL '12 days',
    NOW() + INTERVAL '12 days' + INTERVAL '2 hours',
    -6.1948000, 106.8231000,
    false, NOW(), NOW()
  ),
  (
    '51111111-1111-4111-8111-111111111103',
    'Kerja Bakti Bulanan',
    'Kerja bakti rutin membersihkan saluran air dan area taman.',
    'Lapangan RT 05',
    NOW() + INTERVAL '5 days',
    NOW() + INTERVAL '5 days' + INTERVAL '3 hours',
    -6.1944000, 106.8229000,
    true, NOW(), NOW()
  ),
  (
    '51111111-1111-4111-8111-111111111104',
    'Kerja Bakti Hari Ini (Demo)',
    'Kegiatan demonstrasi yang sedang berlangsung agar alur absensi dapat diuji.',
    'Lapangan RT 05',
    NOW() - INTERVAL '1 hour',
    NOW() + INTERVAL '3 hours',
    -6.1944000, 106.8229000,
    true, NOW(), NOW()
  ),
  (
    '51111111-1111-4111-8111-111111111105',
    'Sosialisasi Program (Demo Tanpa Lokasi)',
    'Kegiatan demonstrasi tanpa titik koordinat; absensi tidak dapat dibuka untuk kegiatan ini.',
    'Balai RW 08',
    NOW() + INTERVAL '1 day',
    NOW() + INTERVAL '1 day' + INTERVAL '2 hours',
    NULL, NULL,
    false, NOW(), NOW()
  )
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 6. Berita lingkungan (News)
-- ----------------------------------------------------------------------------
INSERT INTO public."News" (
  id, "authorId", judul, konten, kategori, "gambarUrl", "createdAt", "updatedAt"
)
VALUES
  (
    '61111111-1111-4111-8111-111111111101',
    '11111111-1111-4111-8111-111111111111',
    'Jadwal Pengambilan Sampah Berubah',
    'Mulai pekan depan, pengambilan sampah dilakukan pukul 06.00 WIB agar tidak menumpuk di depan rumah warga.',
    'Lingkungan',
    NULL,
    NOW() - INTERVAL '6 days', NOW() - INTERVAL '6 days'
  ),
  (
    '61111111-1111-4111-8111-111111111102',
    '11111111-1111-4111-8111-111111111111',
    'Pos Ronda Gang 2-3 Diresmikan',
    'Pos ronda baru di Gang 2-3 sudah beroperasi dan dilengkapi lampu penerangan serta kotak P3K.',
    'Keamanan',
    NULL,
    NOW() - INTERVAL '14 days', NOW() - INTERVAL '14 days'
  ),
  (
    '61111111-1111-4111-8111-111111111103',
    '11111111-1111-4111-8111-111111111111',
    'Pendaftaran Bansos Dibuka',
    'Warga yang memenuhi kriteria dapat mendaftar bantuan sosial di sekretariat RT sampai akhir bulan.',
    'Pengumuman',
    NULL,
    NOW() - INTERVAL '20 days', NOW() - INTERVAL '20 days'
  )
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 7. Notifikasi warga (Notification)
-- ----------------------------------------------------------------------------
INSERT INTO public."Notification" (id, "userId", judul, pesan, "isRead", "createdAt")
VALUES
  (
    '71111111-1111-4111-8111-111111111101',
    '11111111-1111-4111-8111-111111111111',
    'Iuran November menunggu verifikasi',
    'Bukti transfer iuran November sudah diterima dan sedang diverifikasi pengurus keuangan.',
    FALSE,
    NOW() - INTERVAL '3 days'
  ),
  (
    '71111111-1111-4111-8111-111111111102',
    '11111111-1111-4111-8111-111111111111',
    'Agenda kerja bakti',
    'Kerja bakti bulanan dijadwalkan akhir pekan depan pukul 07.00 WIB.',
    TRUE,
    NOW() - INTERVAL '5 days'
  )
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 7b. Aspirasi warga (Aspiration, AspirationSupport, AspirationComment)
-- ----------------------------------------------------------------------------
INSERT INTO public."Aspiration" (
  id, "userId", judul, isi, kategori, status, "gambarUrl", "gambarCaption",
  tanggapan, "tanggapanOleh", "createdAt", "updatedAt"
)
VALUES
  (
    '91111111-1111-4111-8111-111111111101',
    '11111111-1111-4111-8111-111111111111',
    'Penambahan Titik Lampu Jalan LED Tenaga Surya di Gang 3 & Pos Ronda',
    'Kondisi jalan gang 3 cukup gelap saat malam hari, rawan bagi lansia dan anak-anak yang pulang les atau mengaji. Kami usulkan pengadaan 3 lampu solar panel otomatis.',
    'Fasilitas Umum',
    'DIPROSES',
    'https://images.unsplash.com/photo-1542601906990-b4d3fb778b09?auto=format&fit=crop&w=600&q=80',
    'Kondisi Tiang Gang 3 Saat Malam',
    'Alhamdulillah usulan disetujui musyawarah warga. Material 3 set lampu solar cell 100W sudah dibeli via Kas RT. Pemasangan serentak Minggu besok saat kerja bakti.',
    'Ketua RT 05 (Demo)',
    NOW() - INTERVAL '2 days', NOW()
  ),
  (
    '91111111-1111-4111-8111-111111111102',
    '11111111-1111-4111-8111-111111111111',
    'Jadwal Kerja Bakti Khusus Pembersihan Gorong-gorong Induk Saluran RW',
    'Menjelang musim hujan deras, endapan lumpur dan sampah daun di saluran depan gerbang barat sudah mengendap setinggi 30cm. Perlu pengerukan gotong royong sebelum terjadi luapan banjir.',
    'Kebersihan',
    'DIAJUKAN',
    NULL, NULL, NULL, NULL,
    NOW() - INTERVAL '1 day', NOW()
  ),
  (
    '91111111-1111-4111-8111-111111111103',
    '11111111-1111-4111-8111-111111111111',
    'Pengadaan Tong Sampah Terpilah (Organik & Anorganik) di Area Taman Bermain RT',
    'Taman RT sering digunakan anak-anak sore hari. Butuh pemilahan wadah sampah agar tidak berserakan dan mendidik kepedulian lingkungan sejak dini.',
    'Kebersihan',
    'SELESAI',
    'https://images.unsplash.com/photo-1532996122724-e3c54a0b15b?auto=format&fit=crop&w=600&q=80',
    'Realisasi Tong Sampah Terpilah',
    NULL, NULL,
    NOW() - INTERVAL '7 days', NOW()
  )
ON CONFLICT (id) DO NOTHING;

INSERT INTO public."AspirationSupport" (id, "aspirationId", "userId", "createdAt")
VALUES
  ('92111111-1111-4111-8111-111111111101', '91111111-1111-4111-8111-111111111101', '11111111-1111-4111-8111-111111111113', NOW() - INTERVAL '2 days'),
  ('92111111-1111-4111-8111-111111111102', '91111111-1111-4111-8111-111111111102', '11111111-1111-4111-8111-111111111112', NOW() - INTERVAL '1 day'),
  ('92111111-1111-4111-8111-111111111103', '91111111-1111-4111-8111-111111111103', '11111111-1111-4111-8111-111111111112', NOW() - INTERVAL '7 days'),
  ('92111111-1111-4111-8111-111111111104', '91111111-1111-4111-8111-111111111103', '11111111-1111-4111-8111-111111111113', NOW() - INTERVAL '7 days')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public."AspirationComment" (id, "aspirationId", "userId", isi, "createdAt")
VALUES
  (
    '93111111-1111-4111-8111-111111111101',
    '91111111-1111-4111-8111-111111111102',
    '11111111-1111-4111-8111-111111111112',
    'Terima kasih usulannya. Jadwal pengerukan kami bahas pada musyawarah akhir pekan ini.',
    NOW() - INTERVAL '1 day'
  )
ON CONFLICT (id) DO NOTHING;

INSERT INTO public."AspirationStatusHistory" (
  id, "aspirationId", "fromStatus", "toStatus", "changedBy", alasan, "createdAt"
)
VALUES
  ('94111111-1111-4111-8111-111111111101', '91111111-1111-4111-8111-111111111101', 'DIAJUKAN', 'DIPROSES', '11111111-1111-4111-8111-111111111112', 'Disetujui musyawarah warga', NOW() - INTERVAL '2 days'),
  ('94111111-1111-4111-8111-111111111102', '91111111-1111-4111-8111-111111111103', 'DIAJUKAN', 'DIPROSES', '11111111-1111-4111-8111-111111111112', NULL, NOW() - INTERVAL '7 days'),
  ('94111111-1111-4111-8111-111111111103', '91111111-1111-4111-8111-111111111103', 'DIPROSES', 'SELESAI', '11111111-1111-4111-8111-111111111112', 'Tong terpilah terpasang di taman RT', NOW() - INTERVAL '6 days')
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 8. Inventaris (Asset) dan peminjaman (AssetLoan)
-- ----------------------------------------------------------------------------
INSERT INTO public."Asset" (
  id, "namaAset", kategori, kondisi, "stokTotal", "stokTersedia", "createdAt", "updatedAt"
)
VALUES
  ('81111111-1111-4111-8111-111111111101', 'Tenda Lipat 3x3',        'Perlengkapan Acara', 'BAIK', 6, 5, NOW(), NOW()),
  ('81111111-1111-4111-8111-111111111102', 'Kursi Plastik',          'Perlengkapan Acara', 'BAIK', 80, 80, NOW(), NOW()),
  ('81111111-1111-4111-8111-111111111103', 'Speaker Portabel',       'Elektronik', 'BAIK', 2, 2, NOW(), NOW()),
  ('81111111-1111-4111-8111-111111111104', 'Mesin Pemotong Rumput',  'Peralatan Kerja', 'BAIK', 1, 0, NOW(), NOW()),
  ('81111111-1111-4111-8111-111111111105', 'Cangkul',                'Peralatan Kerja', 'BAIK', 10, 10, NOW(), NOW()),
  ('81111111-1111-4111-8111-111111111106', 'Sekop',                  'Peralatan Kerja', 'BAIK', 10, 10, NOW(), NOW()),
  ('81111111-1111-4111-8111-111111111107', 'Sapu Halaman',           'Peralatan Kerja', 'BAIK', 12, 12, NOW(), NOW()),
  ('81111111-1111-4111-8111-111111111108', 'Tikar Lipat',            'Perlengkapan Acara', 'BAIK', 8, 8, NOW(), NOW()),
  ('81111111-1111-4111-8111-111111111109', 'Terop Kegiatan',         'Perlengkapan Acara', 'BAIK', 2, 2, NOW(), NOW()),
  ('81111111-1111-4111-8111-111111111110', 'Gerobak Sorong (Arko)',  'Peralatan Kerja', 'BAIK', 4, 4, NOW(), NOW())
ON CONFLICT (id) DO NOTHING;

INSERT INTO public."AssetLoan" (
  id, "assetId", "userId", "jumlahPinjam", "tanggalMulai", "tanggalSelesai",
  status, "createdAt", "updatedAt"
)
VALUES (
  '82111111-1111-4111-8111-111111111101',
  '81111111-1111-4111-8111-111111111101',
  '11111111-1111-4111-8111-111111111111',
  1,
  NOW() + INTERVAL '3 days',
  NOW() + INTERVAL '4 days',
  'DIAJUKAN',
  NOW() - INTERVAL '1 day', NOW() - INTERVAL '1 day'
)
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 9. Surat pengantar (Letter)
-- status: PENDING, DIPROSES, SELESAI, DITOLAK
-- ----------------------------------------------------------------------------
INSERT INTO public."Letter" (
  id, "userId", "jenisSurat", keperluan, status, "qrToken", "filePdf",
  "createdAt", "updatedAt"
)
VALUES
  (
    '91111111-1111-4111-8111-111111111101',
    '11111111-1111-4111-8111-111111111111',
    'Surat Pengantar Domisili',
    'Keperluan pendaftaran sekolah anak.',
    'SELESAI',
    'demo-qr-domisili-0001',
    NULL,
    NOW() - INTERVAL '25 days', NOW() - INTERVAL '24 days'
  ),
  (
    '91111111-1111-4111-8111-111111111102',
    '11111111-1111-4111-8111-111111111111',
    'Surat Pengantar SKCK',
    'Keperluan melengkapi berkas lamaran kerja.',
    'PENDING',
    NULL,
    NULL,
    NOW() - INTERVAL '2 days', NOW() - INTERVAL '2 days'
  )
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 10. Buku tamu (Guest)
-- ----------------------------------------------------------------------------
INSERT INTO public."Guest" (
  id, "userId", "namaTamu", "nikTamu", hubungan, "tglMulai", "tglSelesai",
  status, "createdAt"
)
VALUES (
  'a1111111-1111-4111-8111-111111111101',
  '11111111-1111-4111-8111-111111111111',
  'Siti Rahmawati',
  '3174012345670001',
  'Keluarga',
  NOW() - INTERVAL '1 day',
  NOW() + INTERVAL '2 days',
  'MENGINAP',
  NOW() - INTERVAL '1 day'
)
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 11. Absensi kegiatan (Attendance)
-- fotoSelfie wajib; data ini fiktif untuk demo.
-- ----------------------------------------------------------------------------
INSERT INTO public."Attendance" (
  id, "eventId", "userId", "waktuAbsen", "fotoSelfie", latitude, longitude, "isMocked"
)
VALUES (
  'b1111111-1111-4111-8111-111111111101',
  '51111111-1111-4111-8111-111111111101',
  '11111111-1111-4111-8111-111111111111',
  NOW() - INTERVAL '30 days',
  'demo/selfie-kerja-bakti.jpg',
  -6.1944000,
  106.8229000,
  TRUE
)
ON CONFLICT DO NOTHING;

COMMIT;
