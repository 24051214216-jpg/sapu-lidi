// Status laporan SOS sesuai public."SosRequest".status.
export const SOS_STATUS = Object.freeze({
  MENUNGGU: 'MENUNGGU',
  DIPROSES: 'DIPROSES',
  SELESAI: 'SELESAI',
});

export const SOS_STATUS_VALUES = Object.freeze(Object.values(SOS_STATUS));

export const SOS_STATUS_LABEL = Object.freeze({
  MENUNGGU: 'Menunggu',
  DIPROSES: 'Diproses',
  SELESAI: 'Selesai',
});

// Kategori yang dipilih di form darurat. Sama dengan pilihan yang
// ditampilkan pada halaman SOS. Tidak ada tabel kategori di database,
// sehingga nilai disimpan sebagai teks pada public."SosRequest".kategori.
export const SOS_CATEGORIES = Object.freeze([
  'Pos Ronda',
  'Damkar & Warga',
  'Ambulans RW',
  'Tim Reaksi Bencana',
]);

export const SOS_CATEGORY_VALUES = Object.freeze(SOS_CATEGORIES);
