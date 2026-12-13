// Konstanta modul keuangan SapuLidi.

export const PAYMENT_STATUS = Object.freeze({
  PENDING: 'PENDING',
  DITERIMA: 'DITERIMA',
  DITOLAK: 'DITOLAK',
});

export const PAYMENT_STATUS_VALUES = Object.freeze(
  Object.values(PAYMENT_STATUS),
);

export const PAYMENT_STATUS_LABEL = Object.freeze({
  PENDING: 'Menunggu verifikasi',
  DITERIMA: 'Diterima',
  DITOLAK: 'Ditolak',
});

// Nilai yang boleh dikirimkan pengurus saat memverifikasi pembayaran.
export const PAYMENT_DECISIONS = Object.freeze([
  PAYMENT_STATUS.DITERIMA,
  PAYMENT_STATUS.DITOLAK,
]);

// Label peran pengurus untuk tampilan kontak.
export const ROLE_LABEL = Object.freeze({
  KETUA_RT: 'Ketua RT',
  KOORDINATOR: 'Koordinator',
  PETUGAS_KEAMANAN: 'Petugas Keamanan',
});

// Batas berkas bukti transfer.
export const MAX_PROOF_BYTES = 5 * 1024 * 1024;

export const ALLOWED_PROOF_MIME_TYPES = Object.freeze([
  'image/jpeg',
  'image/png',
  'image/webp',
]);

export const PROOF_EXTENSIONS = Object.freeze({
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
});
