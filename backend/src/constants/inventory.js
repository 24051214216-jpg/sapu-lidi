/**
 * Konstanta modul inventaris.
 *
 * Nilai status mengikuti dokumentasi proyek pada `database/README.md`:
 * DIAJUKAN, DISETUJUI, DITOLAK, DIKEMBALIKAN. Tidak ada status DIPINJAM
 * pada skema/dokumentasi, sehingga persetujuan langsung diikuti status
 * pengembalian.
 */
export const LOAN_STATUS = Object.freeze({
  DIAJUKAN: 'DIAJUKAN',
  DISETUJUI: 'DISETUJUI',
  DITOLAK: 'DITOLAK',
  DIKEMBALIKAN: 'DIKEMBALIKAN',
});

export const LOAN_STATUS_VALUES = Object.freeze(
  Object.values(LOAN_STATUS),
);

export const LOAN_STATUS_LABEL = Object.freeze({
  DIAJUKAN: 'Menunggu Persetujuan',
  DISETUJUI: 'Disetujui',
  DITOLAK: 'Ditolak',
  DIKEMBALIKAN: 'Dikembalikan',
});

/** Aturan masa pinjam yang sudah tampil pada form katalog. */
export const MAX_LOAN_DAYS = 3;

/** Batas jumlah pengajuan dalam satu permintaan. */
export const MAX_LOAN_QUANTITY = 1000;
