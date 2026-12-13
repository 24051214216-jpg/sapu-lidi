import {
  SOS_STATUS,
  SOS_STATUS_LABEL,
} from '../constants/emergency.js';
import { ROLE_LABEL } from '../constants/finance.js';
import {
  canManageSosRequestStatus,
  canTransitionSosStatus,
  canViewAllSosRequests,
} from '../policies/emergency.policy.js';
import * as emergencyRepository from '../repositories/emergency.repository.js';
import * as financeRepository from '../repositories/finance.repository.js';
import { AppError } from '../utils/app_error.js';

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);

  if (Number.isNaN(date.getTime())) return null;

  return date.toISOString();
}

/**
 * Kontak darurat lingkungan dari data pengguna: petugas keamanan,
 * Ketua RT, dan koordinator yang aktif.
 */
export async function getEmergencyContacts(
  repository = financeRepository,
) {
  const rows = await repository.findContactsByRoles([
    'PETUGAS_KEAMANAN',
    'KETUA_RT',
    'KOORDINATOR',
  ]);

  return {
    contacts: rows.map((row) => ({
      id: row.id,
      nama: row.nama,
      noHp: row.noHp,
      role: row.role,
      roleLabel: ROLE_LABEL[row.role] ?? row.role,
      blokRumah: row.blokRumah ?? null,
      noRumah: row.noRumah ?? null,
    })),
  };
}

export function formatSosRequest(row) {
  const status = row.status ?? SOS_STATUS.MENUNGGU;

  return {
    id: row.id,
    userId: row.userId,
    kategori: row.kategori,
    latitude: row.latitude,
    longitude: row.longitude,
    status,
    statusLabel: SOS_STATUS_LABEL[status] ?? status,
    isFinal: status === SOS_STATUS.SELESAI,
    namaPelapor: row.namaPelapor ?? null,
    noHpPemohon: row.noHpPemohon ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    createdAt: isoOrNull(row.createdAt),
    updatedAt: isoOrNull(row.updatedAt),
  };
}

/**
 * Warga hanya melihat laporan miliknya; peran yang dapat melihat semua
 * melihat seluruh laporan.
 */
export async function listSosRequests(
  { userId, role, status = null, limit = 50 },
  repository = emergencyRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const rows = canViewAllSosRequests(role)
    ? await repository.findAllSosRequests({ status, limit })
    : await repository.findSosRequestsByUser(userId, { status, limit });

  const sosRequests = rows.map(formatSosRequest);

  return { sosRequests, total: sosRequests.length };
}

/** Laporan baru hanya untuk akun berperan WARGA dan selalu berstatus MENUNGGU. */
export async function createSosRequest(
  { userId, role, input },
  repository = emergencyRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (role !== 'WARGA') {
    throw new AppError(
      'Hanya warga yang dapat mengirim laporan SOS.',
      403,
    );
  }

  const sosRequest = await repository.createSosRequest({
    userId,
    kategori: input.kategori,
    latitude: input.latitude,
    longitude: input.longitude,
  });

  return formatSosRequest(sosRequest);
}

/** Perubahan status hanya oleh peran yang ditentukan dan mengikuti alur yang sah. */
export async function updateSosRequestStatus(
  { userId, role, sosId, status },
  repository = emergencyRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canManageSosRequestStatus(role)) {
    throw new AppError(
      'Hanya peran KETUA_RT dan PETUGAS_KEAMANAN yang berwenang '
      + 'mengubah status laporan.',
      403,
    );
  }

  const sosRequest = await repository.findSosRequestById(sosId);

  if (!sosRequest) {
    throw new AppError('Laporan SOS tidak ditemukan.', 404);
  }

  if (sosRequest.status === status) {
    throw new AppError(
      `Status laporan sudah ${SOS_STATUS_LABEL[status] ?? status}.`,
      409,
    );
  }

  if (!canTransitionSosStatus(sosRequest.status, status)) {
    throw new AppError(
      'Perubahan status tidak diizinkan dari status saat ini.',
      409,
    );
  }

  const updated = await repository.updateSosRequestStatus(sosId, status);

  if (!updated) {
    throw new AppError('Laporan SOS tidak ditemukan.', 404);
  }

  return formatSosRequest(updated);
}
