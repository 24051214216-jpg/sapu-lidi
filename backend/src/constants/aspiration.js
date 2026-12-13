// Status aspirasi warga pada tabel public."Aspiration".status.
export const ASPIRATION_STATUS = Object.freeze({
  DIAJUKAN: 'DIAJUKAN',
  DIPROSES: 'DIPROSES',
  SELESAI: 'SELESAI',
  DITOLAK: 'DITOLAK',
});

export const ASPIRATION_STATUS_VALUES = Object.freeze(
  Object.values(ASPIRATION_STATUS),
);

// Label tampilan mengikuti halaman Aspirasi yang sudah ada.
export const ASPIRATION_STATUS_LABEL = Object.freeze({
  DIAJUKAN: 'Ditinjau Pengurus',
  DIPROSES: 'Sedang Dikerjakan',
  SELESAI: 'Selesai Terealisasi',
  DITOLAK: 'Ditolak',
});

// Transisi status yang sah. SELESAI dan DITOLAK bersifat final.
export const ASPIRATION_TRANSITIONS = Object.freeze({
  DIAJUKAN: Object.freeze([
    ASPIRATION_STATUS.DIPROSES,
    ASPIRATION_STATUS.DITOLAK,
  ]),
  DIPROSES: Object.freeze([
    ASPIRATION_STATUS.SELESAI,
    ASPIRATION_STATUS.DITOLAK,
  ]),
  SELESAI: Object.freeze([]),
  DITOLAK: Object.freeze([]),
});

// Kategori kanonis mengikuti chip dan formulir halaman Aspirasi.
export const ASPIRATION_CATEGORIES = Object.freeze([
  'Fasilitas Umum',
  'Kebersihan',
  'Keamanan',
  'Sosial',
]);
