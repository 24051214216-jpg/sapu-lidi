import fs from 'node:fs';
import path from 'node:path';
import { randomUUID } from 'node:crypto';

import {
  LETTER_STATUS,
  LETTER_STATUS_LABEL,
  LETTER_TYPES,
} from '../constants/letter.js';
import { letterStorageDir } from '../config/upload.config.js';
import {
  canManageLetterStatus,
  canTransitionLetterStatus,
  canViewAllLetters,
} from '../policies/letter.policy.js';
import * as financeRepository from '../repositories/finance.repository.js';
import { AppError } from '../utils/app_error.js';
import * as letterRepository from '../repositories/letter_request.repository.js';
import {
  buildOfficialLetterPdf,
  buildReceiptPdf,
} from './letter_document.service.js';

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
  const isDone = status === LETTER_STATUS.SELESAI;

  return {
    id: row.id,
    kodePengajuan: displayCode(row.id),
    userId: row.userId,
    jenisSurat: row.jenisSurat,
    keperluan: row.keperluan,
    status,
    statusLabel: LETTER_STATUS_LABEL[status] ?? status,
    isFinal: isDone
      || status === LETTER_STATUS.DITOLAK,
    // PDF resmi + QR hanya tersedia setelah Ketua RT menyetujui surat.
    hasOfficialPdf: isDone,
    qrToken: isDone ? (row.qrToken ?? null) : null,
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
  dependencies = {},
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

  // Persetujuan Ketua RT menerbitkan surat resmi (PDF + QR) sekaligus.
  // Bila penerbitan gagal sesaat, PDF dibuat ulang saat diunduh.
  if (status === LETTER_STATUS.SELESAI) {
    try {
      const issued = await ensureOfficialPdf(updated, repository, dependencies);

      return formatLetter(issued);
    } catch (error) {
      console.error(error);
    }
  }

  return formatLetter(updated);
}

/**
 * Memastikan berkas PDF resmi surat tersedia di storage dan kolom
 * qrToken/filePdf terisi. Mengembalikan baris surat terbaru.
 */
async function ensureOfficialPdf(
  letter,
  repository = letterRepository,
  dependencies = {},
) {
  const contacts = dependencies.contacts ?? financeRepository;
  const qrToken = letter.qrToken ?? randomUUID();
  const filePdf = `${letter.id}.pdf`;
  const absolutePath = path.join(letterStorageDir, filePdf);

  if (!fs.existsSync(absolutePath)) {
    const ketuaRows = await contacts.findContactsByRoles(['KETUA_RT']);
    const pdf = await buildOfficialLetterPdf({
      letter: { ...formatLetter(letter), ...letter, qrToken },
      namaKetuaRt: ketuaRows[0]?.nama ?? null,
    });

    fs.writeFileSync(absolutePath, pdf);
  }

  if (!letter.qrToken || !letter.filePdf) {
    const updated = await repository.updateLetterIssuance(
      letter.id,
      qrToken,
      filePdf,
    );

    if (updated) return updated;
  }

  return letter;
}

function assertCanViewLetter(letter, { userId, role }) {
  if (letter.userId !== userId && !canViewAllLetters(role)) {
    throw new AppError('Kamu tidak berhak melihat pengajuan ini.', 403);
  }
}

/**
 * Path berkas PDF resmi. Hanya pemilik/pengurus berwenang dan hanya
 * setelah surat disetujui (status SELESAI). PDF dibuat ulang bila
 * berkas belum ada di storage.
 */
export async function getOfficialLetterPdf(
  { userId, role, letterId },
  repository = letterRepository,
  dependencies = {},
) {
  const letter = await repository.findLetterById(letterId);

  if (!letter) {
    throw new AppError('Pengajuan surat tidak ditemukan.', 404);
  }

  assertCanViewLetter(letter, { userId, role });

  if (letter.status !== LETTER_STATUS.SELESAI) {
    throw new AppError(
      'PDF surat resmi tersedia setelah pengajuan disetujui Ketua RT.',
      409,
    );
  }

  const issued = await ensureOfficialPdf(letter, repository, dependencies);
  const absolutePath = path.join(letterStorageDir, `${letter.id}.pdf`);

  return {
    absolutePath,
    downloadName: `${displayCode(letter.id)}.pdf`,
    letter: formatLetter(issued),
  };
}

/** Buffer PDF bukti pengajuan untuk status apa pun. */
export async function getLetterReceiptPdf(
  { userId, role, letterId },
  repository = letterRepository,
) {
  const letter = await repository.findLetterById(letterId);

  if (!letter) {
    throw new AppError('Pengajuan surat tidak ditemukan.', 404);
  }

  assertCanViewLetter(letter, { userId, role });

  const pdf = await buildReceiptPdf({ letter: formatLetter(letter) });

  return {
    buffer: pdf,
    downloadName: `bukti-${displayCode(letter.id)}.pdf`,
    letter: formatLetter(letter),
  };
}

/** Verifikasi surat resmi berdasarkan token QR pada PDF. */
export async function verifyLetterByToken(
  token,
  repository = letterRepository,
) {
  const letter = await repository.findLetterByQrToken(token);

  if (!letter) {
    throw new AppError('Surat dengan token QR ini tidak ditemukan.', 404);
  }

  const formatted = formatLetter(letter);

  return {
    kodePengajuan: formatted.kodePengajuan,
    jenisSurat: formatted.jenisSurat,
    namaPemohon: formatted.namaPemohon,
    status: formatted.status,
    statusLabel: formatted.statusLabel,
    createdAt: formatted.createdAt,
    updatedAt: formatted.updatedAt,
  };
}
