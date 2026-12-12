// Semua peran terdaftar dapat membaca agenda kegiatan.
// Tidak ada peran pengelola kegiatan pada tahap read-only ini,
// sehingga tidak ada pembatasan daftar berdasarkan peran.
const VIEW_ROLES = Object.freeze([
  'WARGA',
  'KOORDINATOR',
  'BENDAHARA',
  'KETUA_RT',
  'PETUGAS_KEAMANAN',
]);

export function canViewEvents(role) {
  return VIEW_ROLES.includes(role);
}
