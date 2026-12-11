import { LETTER_STATUS } from '../constants/letter.js';

/** Pengurus yang boleh melihat seluruh pengajuan surat warga. */
const VIEW_ALL_ROLES = Object.freeze(['KETUA_RT', 'KOORDINATOR']);

/** Hanya Ketua RT yang berwenang mengubah status pengajuan. */
const STATUS_MANAGER_ROLES = Object.freeze(['KETUA_RT']);

/**
 * Transisi status yang diizinkan. Status SELESAI dan DITOLAK bersifat final
 * agar riwayat keputusan tidak berubah tanpa jejak.
 */
const TRANSITIONS = Object.freeze({
  PENDING: Object.freeze([
    LETTER_STATUS.DIPROSES,
    LETTER_STATUS.SELESAI,
    LETTER_STATUS.DITOLAK,
  ]),
  DIPROSES: Object.freeze([
    LETTER_STATUS.SELESAI,
    LETTER_STATUS.DITOLAK,
  ]),
  SELESAI: Object.freeze([]),
  DITOLAK: Object.freeze([]),
});

export function canViewAllLetters(role) {
  return VIEW_ALL_ROLES.includes(role);
}

export function canManageLetterStatus(role) {
  return STATUS_MANAGER_ROLES.includes(role);
}

export function canTransitionLetterStatus(fromStatus, toStatus) {
  return (TRANSITIONS[fromStatus] ?? []).includes(toStatus);
}

export function allowedTransitionStatuses(fromStatus) {
  return TRANSITIONS[fromStatus] ?? [];
}
