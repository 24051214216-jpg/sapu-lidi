// Kewenangan modul Community Rewards.
//
// Keputusan MVP saat ini: verifikasi kontribusi hanya dilakukan Ketua RT.
// Cakupan kewenangan Koordinator untuk Rewards belum ditetapkan pada
// `backend/docs/rewards-business-rules.md`, sehingga Koordinator sengaja belum
// diberi akses verifikasi sampai keputusan tersebut dikunci.

// Ringkasan komunitas lintaswarga hanya untuk Ketua RT sesuai revisi
// keputusan visibilitas; akun warga hanya melihat ringkasan miliknya.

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

/** Ringkasan komunitas lintaswarga khusus Ketua RT. */
export function canViewRewardSummaries(role) {
  return role === 'KETUA_RT';
}
