// Konstanta modul Community Rewards SapuLidi.
//
// Nilai poin dan kriteria badge mengikuti `backend/docs/rewards-business-rules.md`:
// satu kegiatan gotong royong layak yang terverifikasi bernilai tetap 2 poin.

export const REWARD_POINTS_PER_CONTRIBUTION = 2;

export const CONTRIBUTION_STATUS = Object.freeze({
  PENDING: 'PENDING',
  VERIFIED: 'VERIFIED',
  REJECTED: 'REJECTED',
});

export const CONTRIBUTION_STATUS_VALUES = Object.freeze(
  Object.values(CONTRIBUTION_STATUS),
);

export const CONTRIBUTION_STATUS_LABEL = Object.freeze({
  PENDING: 'Menunggu verifikasi',
  VERIFIED: 'Terverifikasi',
  REJECTED: 'Ditolak',
});

// Nilai yang boleh dikirimkan verifikator saat memutuskan kontribusi.
export const CONTRIBUTION_DECISIONS = Object.freeze([
  CONTRIBUTION_STATUS.VERIFIED,
  CONTRIBUTION_STATUS.REJECTED,
]);

export const LEDGER_ENTRY_TYPE = Object.freeze({
  EARNED: 'EARNED',
});

export const BADGE_KEYS = Object.freeze({
  RELAWAN_AKTIF: 'RELAWAN_AKTIF',
  SAHABAT_LINGKUNGAN: 'SAHABAT_LINGKUNGAN',
  PAHLAWAN_GOTONG_ROYONG: 'PAHLAWAN_GOTONG_ROYONG',
  WARGA_KONSISTEN: 'WARGA_KONSISTEN',
});

export const BADGES = Object.freeze([
  Object.freeze({
    key: BADGE_KEYS.RELAWAN_AKTIF,
    label: 'Relawan Aktif',
    description: '5 kegiatan layak terverifikasi',
    requiredVerifiedCount: 5,
  }),
  Object.freeze({
    key: BADGE_KEYS.SAHABAT_LINGKUNGAN,
    label: 'Sahabat Lingkungan',
    description: '10 kegiatan layak terverifikasi',
    requiredVerifiedCount: 10,
  }),
  Object.freeze({
    key: BADGE_KEYS.PAHLAWAN_GOTONG_ROYONG,
    label: 'Pahlawan Gotong Royong',
    description: '20 kegiatan layak terverifikasi',
    requiredVerifiedCount: 20,
  }),
  Object.freeze({
    key: BADGE_KEYS.WARGA_KONSISTEN,
    label: 'Warga Konsisten',
    description: '3 kegiatan layak berturut-turut sesuai jadwal',
    requiredStreak: 3,
  }),
]);

export const BADGE_BY_KEY = Object.freeze(
  Object.fromEntries(BADGES.map((badge) => [badge.key, badge])),
);
