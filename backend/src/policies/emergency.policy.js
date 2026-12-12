import { SOS_STATUS } from '../constants/emergency.js';

/** Peran yang dapat melihat seluruh laporan SOS. */
const VIEW_ALL_ROLES = Object.freeze([
  'KETUA_RT',
  'KOORDINATOR',
  'PETUGAS_KEAMANAN',
]);

/** Peran yang dapat mengubah status laporan. */
const MANAGER_ROLES = Object.freeze(['KETUA_RT', 'PETUGAS_KEAMANAN']);

/**
 * Transisi status yang didukung skema/dokumentasi:
 * MENUNGGU -> DIPROSES
 * DIPROSES -> SELESAI
 * SELESAI bersifat final.
 */
const TRANSITIONS = Object.freeze({
  MENUNGGU: Object.freeze([SOS_STATUS.DIPROSES]),
  DIPROSES: Object.freeze([SOS_STATUS.SELESAI]),
  SELESAI: Object.freeze([]),
});

export function canViewAllSosRequests(role) {
  return VIEW_ALL_ROLES.includes(role);
}

export function canManageSosRequestStatus(role) {
  return MANAGER_ROLES.includes(role);
}

export function canTransitionSosStatus(fromStatus, toStatus) {
  return (TRANSITIONS[fromStatus] ?? []).includes(toStatus);
}

export function allowedTransitionStatuses(fromStatus) {
  return TRANSITIONS[fromStatus] ?? [];
}
