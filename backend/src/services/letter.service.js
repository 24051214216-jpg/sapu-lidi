import {
  LETTER_STATUS,
  LETTER_STATUS_LABEL,
  LETTER_TYPES,
} from '../constants/letter.js';
import {
  canManageLetterStatus,
  canTransitionLetterStatus,
  canViewAllLetters,
} from '../policies/letter.policy.js';
import { AppError } from '../utils/app_error.js';
import * as letterRepository from '../repositories/letter_request.repository.js';

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);
  return Number.isNaN(date.getTime()) ? null : date.toISOString();
}

/**
 * Kode pengajuan hanya untuk tampilan daftar. Ini bukan nomor surat resmi,
 * karena tabel public."Letter" tidak memiliki kolom nomor surat.
 */
function displayCode(id) {
  return `ES-${String(id).slice(0, 8).toUpperCase()}`;
}

export function formatLetter(row) {
  const status = row.status ?? LETTER_STATUS.PENDING;

  return {
    id: row.id,
    kodePengajuan: displayCode(row.id),
    userId: row.userId,
    jenisSurat: row.jenisSurat,
    keperluan: row.keperluan,
    status,
    statusLabel: LETTER_STATUS_LABEL[status] ?? status,
    isFinal: status === LETTER_STATUS.SELESAI
      || status === LETTER_STATUS.DITOLAK,
    namaPemohon: row.namaPemohon ?? null,
    noHpPemohon: row.noHpPemohon ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    createdAt: isoOrNull(row.createdAt),
    updatedAt: isoOrNull(row.updatedAt),
  };
}

/** Katalog jenis surat yang tersedia pada form pengajuan. */
export function listLetterTypes() {
  return { types: LETTER_TYPES.map((type) => ({ ...type })) };
}

/**
 * Warga melihat pengajuannya sendiri; Ketua RT dan Koordinator melihat
 * seluruh pengajuan lingkungan.
 */
export async function listLetters(
  { userId, role, status = null, limit = 50 },
  repository = letterRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const rows = canViewAllLetters(role)
    ? await repository.findAllLetters({ status, limit })
    : await repository.findLettersByUser(userId, { status, limit });

  const letters = rows.map(formatLetter);

  return { letters, total: letters.length };
}

/** Detail hanya untuk pemilik atau pengurus yang berwenang membaca semua. */
export async function getLetter(
  { userId, role, letterId },
  repository = letterRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const letter = await repository.findLetterById(letterId);

  if (!letter) {
    throw new AppError('Pengajuan surat tidak ditemukan.', 404);
  }

  if (letter.userId !== userId && !canViewAllLetters(role)) {
    throw new AppError('Kamu tidak berhak melihat pengajuan ini.', 403);
  }

  return formatLetter(letter);
}

/** Pengajuan baru hanya untuk akun berperan WARGA dan selalu berstatus PENDING. */
export async function createLetterRequest(
  { userId, role, input },
  repository = letterRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (role !== 'WARGA') {
    throw new AppError(
      'Hanya warga yang dapat mengajukan surat.',
      403,
    );
  }

  const letter = await repository.createLetter({
    userId,
    jenisSurat: input.jenisSurat,
    keperluan: input.keperluan,
  });

  return formatLetter(letter);
}

/** Perubahan status hanya oleh Ketua RT dan harus mengikuti alur yang sah. */
export async function updateLetterStatus(
  { userId, role, letterId, status },
  repository = letterRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canManageLetterStatus(role)) {
    throw new AppError(
      'Hanya Ketua RT yang berwenang mengubah status pengajuan.',
      403,
    );
  }

  const letter = await repository.findLetterById(letterId);

  if (!letter) {
    throw new AppError('Pengajuan surat tidak ditemukan.', 404);
  }

  if (letter.status === status) {
    throw new AppError(
      `Status pengajuan sudah ${LETTER_STATUS_LABEL[status] ?? status}.`,
      409,
    );
  }

  if (!canTransitionLetterStatus(letter.status, status)) {
    throw new AppError(
      'Perubahan status tidak diizinkan dari status saat ini.',
      409,
    );
  }

  const updated = await repository.updateLetterStatus(letterId, status);

  if (!updated) {
    throw new AppError('Pengajuan surat tidak ditemukan.', 404);
  }

  return formatLetter(updated);
}
