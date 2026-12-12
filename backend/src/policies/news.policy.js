// Pengurus yang boleh mengelola berita: menerbitkan, mengubah,
// menutup (soft-delete), dan mengubah status publikasi.
const MANAGER_ROLES = Object.freeze(['KETUA_RT', 'KOORDINATOR']);

export function canManageNews(role) {
  return MANAGER_ROLES.includes(role);
}

/** Pengurus dapat melihat berita yang belum terbit (antrean verifikasi). */
export function canViewUnpublishedNews(role) {
  return MANAGER_ROLES.includes(role);
}
