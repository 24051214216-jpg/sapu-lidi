// Status publikasi berita pada kolom public."News".status.
// Kabar dari warga berstatus MENUNGGU sampai diverifikasi pengurus;
// berita dari pengurus langsung TERBIT.
export const NEWS_STATUS = Object.freeze({
  MENUNGGU: 'MENUNGGU',
  TERBIT: 'TERBIT',
  DITOLAK: 'DITOLAK',
});

export const NEWS_STATUS_VALUES = Object.freeze(Object.values(NEWS_STATUS));

export const NEWS_STATUS_LABEL = Object.freeze({
  MENUNGGU: 'Menunggu Verifikasi',
  TERBIT: 'Terbit',
  DITOLAK: 'Ditolak',
});

// Kategori kanonis: gabungan kategori seed, chip halaman Berita,
// dan kategori formulir kirim kabar warga.
export const NEWS_CATEGORIES = Object.freeze([
  'Pengumuman',
  'Keamanan',
  'Lingkungan',
  'Kerja Bakti',
  'Kabar Duka',
  'Syukuran & Hajatan',
  'Barang Hilang / Ditemukan',
  'Kabar Umum',
]);

// Cakupan tab halaman Berita berdasarkan kategori.
// Tidak ada kolom cakupan pada tabel, sehingga pemetaan ini
// dinyatakan eksplisit di sini dan bukan ditebak di UI.
export const NEWS_SCOPES = Object.freeze({
  internal: Object.freeze(['Pengumuman', 'Keamanan']),
  lingkungan: Object.freeze([
    'Kerja Bakti',
    'Lingkungan',
    'Kabar Duka',
    'Syukuran & Hajatan',
    'Barang Hilang / Ditemukan',
    'Kabar Umum',
  ]),
});

export const NEWS_SCOPE_VALUES = Object.freeze(Object.keys(NEWS_SCOPES));
