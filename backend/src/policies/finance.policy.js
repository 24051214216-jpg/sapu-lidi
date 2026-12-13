// Kewenangan modul keuangan.
//
// Tidak ada peran BENDAHARA khusus pada tabel User; verifikasi
// pembayaran dilakukan pengurus (Ketua RT / Koordinator), mengikuti
// pola pengelola berita pada news.policy.js.

const VERIFIER_ROLES = Object.freeze(['KETUA_RT', 'KOORDINATOR']);

export function canSubmitPayment(role) {
  return role === 'WARGA';
}

export function canVerifyPayment(role) {
  return VERIFIER_ROLES.includes(role);
}

export function canViewPaymentProof(role) {
  return VERIFIER_ROLES.includes(role);
}
