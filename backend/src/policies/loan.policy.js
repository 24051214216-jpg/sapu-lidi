import { LOAN_STATUS } from '../constants/inventory.js';

/** Pengurus yang boleh melihat seluruh permohonan peminjaman. */
const VIEW_ALL_ROLES = Object.freeze(['KETUA_RT', 'KOORDINATOR']);

/** Hanya Ketua RT yang berwenang menyetujui, menolak, dan menerima kembali. */
const MANAGER_ROLES = Object.freeze(['KETUA_RT']);

/**
 * Transisi status yang didukung skema/dokumentasi:
 * DIAJUKAN -> DISETUJUI / DITOLAK
 * DISETUJUI -> DIKEMBALIKAN
 * DITOLAK dan DIKEMBALIKAN bersifat final.
 */
const TRANSITIONS = Object.freeze({
  DIAJUKAN: Object.freeze([
    LOAN_STATUS.DISETUJUI,
    LOAN_STATUS.DITOLAK,
  ]),
  DISETUJUI: Object.freeze([LOAN_STATUS.DIKEMBALIKAN]),
  DITOLAK: Object.freeze([]),
  DIKEMBALIKAN: Object.freeze([]),
});

export function canViewAllLoans(role) {
  return VIEW_ALL_ROLES.includes(role);
}

export function canManageLoans(role) {
  return MANAGER_ROLES.includes(role);
}

export function canTransitionLoanStatus(fromStatus, toStatus) {
  return (TRANSITIONS[fromStatus] ?? []).includes(toStatus);
}

export function allowedLoanStatuses(fromStatus) {
  return TRANSITIONS[fromStatus] ?? [];
}
