/**
 * Katalog E-Surat for SapuLidi.
 *
 * Daftar ini harus sama dengan kategori yang tampil pada halaman
 * `letter_request_page.dart`. Tidak ada tabel katalog di database,
 * sehingga nilai `jenisSurat` disimpan sebagai teks pada public."Letter".
 */
export const LETTER_TYPES = Object.freeze([
  {
    jenisSurat: 'Surat Pengantar RT',
    deskripsi: 'Pengantar administrasi dan keperluan warga',
  },
  {
    jenisSurat: 'Surat Keterangan Domisili',
    deskripsi: 'Bukti tempat tinggal sementara / buka rekening bank',
  },
  {
    jenisSurat: 'Pengantar Nikah (Model N1-N4)',
    deskripsi: 'Pengurusan pendaftaran pernikahan di KUA / Catatan Sipil',
  },
  {
    jenisSurat: 'Keterangan Usaha (SKU)',
    deskripsi: 'Pengajuan KUR UMKM, izin usaha mikro, perbankan',
  },
  {
    jenisSurat: 'Pindah Domisili / Keterangan Kematian',
    deskripsi: 'Penerbitan surat jalan pindah KK atau akta lelayu',
  },
]);

export const LETTER_TYPE_VALUES = Object.freeze(
  LETTER_TYPES.map((type) => type.jenisSurat),
);

export const LETTER_STATUS = Object.freeze({
  PENDING: 'PENDING',
  DIPROSES: 'DIPROSES',
  SELESAI: 'SELESAI',
  DITOLAK: 'DITOLAK',
});

export const LETTER_STATUS_VALUES = Object.freeze(
  Object.values(LETTER_STATUS),
);

export const LETTER_STATUS_LABEL = Object.freeze({
  PENDING: 'Menunggu Verifikasi',
  DIPROSES: 'Sedang Diproses',
  SELESAI: 'Selesai',
  DITOLAK: 'Ditolak',
});
