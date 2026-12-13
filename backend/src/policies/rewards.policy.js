// Kewenangan modul Community Rewards.
//
// Keputusan MVP saat ini: verifikasi kontribusi hanya dilakukan Ketua RT.
// Cakupan kewenangan Koordinator untuk Rewards belum ditetapkan pada
// `docs/rewards-business-rules.md`, sehingga Koordinator sengaja belum
// diberi akses verifikasi sampai keputusan tersebut dikunci.

const SUMMARY_VIEWER_ROLES = Object.freeze([
  'WARGA',
  'KETUA_RT',
  'KOORDINATOR',
  'PETUGAS_KEAMANAN',
]);

/** Hanya warga yang dapat mengajukan kontribusi dari absensinya sendiri. */
export function canSubmitContribution(role) {
  return role === 'WARGA';
}

/** Verifikator Rewards pada MVP adalah Ketua RT. */
export function canVerifyContribution(role) {
  return role === 'KETUA_RT';
}

/** Pengurus yang dapat membuka antrean verifikasi Rewards pada MVP. */
export function canViewPendingContributions(role) {
  return canVerifyContribution(role);
}

/** Ringkasan publik hanya berisi nama, poin, badge, dan jumlah terverifikasi. */
export function canViewRewardSummaries(role) {
  return SUMMARY_VIEWER_ROLES.includes(role);
}
