import {
  LOAN_STATUS,
  LOAN_STATUS_LABEL,
  MAX_LOAN_DAYS,
} from '../constants/inventory.js';
import {
  canManageLoans,
  canTransitionLoanStatus,
  canViewAllLoans,
} from '../policies/loan.policy.js';
import * as assetRepository from '../repositories/inventory_item.repository.js';
import * as loanRepository from '../repositories/loan.repository.js';
import { AppError } from '../utils/app_error.js';
import { withTransaction } from '../utils/transaction.js';

function formatDateOnly(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);

  if (Number.isNaN(date.getTime())) return null;

  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');

  return `${year}-${month}-${day}`;
}

function todayDateOnly(now = new Date()) {
  return formatDateOnly(now);
}

function countDays(start, end) {
  const startDate = new Date(`${formatDateOnly(start)}T00:00:00Z`);
  const endDate = new Date(`${formatDateOnly(end)}T00:00:00Z`);

  return Math.round(
    (endDate.getTime() - startDate.getTime()) / (24 * 60 * 60 * 1000),
  ) + 1;
}

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);
  return Number.isNaN(date.getTime()) ? null : date.toISOString();
}

export function formatLoan(row) {
  const status = row.status ?? LOAN_STATUS.DIAJUKAN;

  return {
    id: row.id,
    assetId: row.assetId,
    userId: row.userId,
    jumlahPinjam: Number(row.jumlahPinjam ?? 0),
    tanggalMulai: formatDateOnly(row.tanggalMulai),
    tanggalSelesai: formatDateOnly(row.tanggalSelesai),
    durasi: countDays(row.tanggalMulai, row.tanggalSelesai),
    status,
    statusLabel: LOAN_STATUS_LABEL[status] ?? status,
    isFinal: status === LOAN_STATUS.DITOLAK
      || status === LOAN_STATUS.DIKEMBALIKAN,
    assetNama: row.namaAset ?? null,
    assetKategori: row.kategori ?? null,
    namaPemohon: row.namaPemohon ?? null,
    noHpPemohon: row.noHpPemohon ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    createdAt: isoOrNull(row.createdAt),
    updatedAt: isoOrNull(row.updatedAt),
  };
}

/**
 * Warga melihat permohonannya sendiri; Ketua RT dan Koordinator melihat
 * seluruh permohonan inventaris.
 */
export async function listLoans(
  { userId, role, status = null, limit = 50 },
  repository = loanRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const rows = canViewAllLoans(role)
    ? await repository.findAllLoans({ status, limit })
    : await repository.findLoansByUser(userId, { status, limit });

  const loans = rows.map(formatLoan);

  return { loans, total: loans.length };
}

/**
 * Pengajuan baru hanya untuk WARGA. Stok belum dikurangi pada tahap ini;
 * pengurangan dilakukan atomik saat Ketua RT menyetujui permohonan.
 */
export async function createLoanRequest(
  { userId, role, input, now = new Date() },
  dependencies = {},
) {
  const loans = dependencies.loanRepository ?? loanRepository;
  const assets = dependencies.assetRepository ?? assetRepository;

  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (role !== 'WARGA') {
    throw new AppError(
      'Hanya warga yang dapat mengajukan peminjaman.',
      403,
    );
  }

  const asset = await assets.findAssetById(input.assetId);

  if (!asset) {
    throw new AppError('Aset tidak ditemukan.', 404);
  }

  if (input.tanggalMulai < todayDateOnly(now)) {
    throw new AppError(
      'Tanggal mulai peminjaman tidak boleh di masa lalu.',
      400,
    );
  }

  const duration = countDays(input.tanggalMulai, input.tanggalSelesai);

  if (duration < 1) {
    throw new AppError(
      'Tanggal selesai tidak boleh sebelum tanggal mulai.',
      400,
    );
  }

  if (duration > MAX_LOAN_DAYS) {
    throw new AppError(
      `Durasi peminjaman maksimal ${MAX_LOAN_DAYS} hari.`,
      400,
    );
  }

  if (input.jumlahPinjam > Number(asset.stokTersedia ?? 0)) {
    throw new AppError(
      `Stok tersedia hanya ${asset.stokTersedia}.`,
      409,
    );
  }

  const loan = await loans.createLoan({
    assetId: input.assetId,
    userId,
    jumlahPinjam: input.jumlahPinjam,
    tanggalMulai: input.tanggalMulai,
    tanggalSelesai: input.tanggalSelesai,
  });

  return formatLoan(loan);
}

/**
 * Perubahan status hanya oleh Ketua RT dan dijalankan dalam transaksi.
 * Persetujuan mengurangi stok secara atomik; pengembalian mengembalikannya.
 */
export async function updateLoanStatus(
  { userId, role, loanId, status },
  dependencies = {},
) {
  const loans = dependencies.loanRepository ?? loanRepository;
  const assets = dependencies.assetRepository ?? assetRepository;
  const runTransaction = dependencies.transactionRunner ?? withTransaction;

  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canManageLoans(role)) {
    throw new AppError(
      'Hanya Ketua RT yang berwenang memproses peminjaman.',
      403,
    );
  }

  return runTransaction(async (client) => {
    const loan = await loans.findLoanForUpdate(loanId, client);

    if (!loan) {
      throw new AppError('Permohonan peminjaman tidak ditemukan.', 404);
    }

    if (loan.status === status) {
      throw new AppError(
        `Status peminjaman sudah ${LOAN_STATUS_LABEL[status] ?? status}.`,
        409,
      );
    }

    if (!canTransitionLoanStatus(loan.status, status)) {
      throw new AppError(
        'Perubahan status tidak diizinkan dari status saat ini.',
        409,
      );
    }

    if (status === LOAN_STATUS.DISETUJUI) {
      const asset = await assets.findAssetForUpdate(loan.assetId, client);

      if (!asset) {
        throw new AppError('Aset tidak ditemukan.', 404);
      }

      if (loan.jumlahPinjam > Number(asset.stokTersedia ?? 0)) {
        throw new AppError(
          `Stok tersedia hanya ${asset.stokTersedia}. `
            + 'Permohonan tidak dapat disetujui.',
          409,
        );
      }

      const updatedStock = await assets.decrementAvailableStock(
        loan.assetId,
        loan.jumlahPinjam,
        client,
      );

      if (!updatedStock) {
        throw new AppError(
          'Stok aset berubah saat diproses. Silakan coba lagi.',
          409,
        );
      }
    }

    if (status === LOAN_STATUS.DIKEMBALIKAN) {
      const updatedStock = await assets.incrementAvailableStock(
        loan.assetId,
        loan.jumlahPinjam,
        client,
      );

      if (!updatedStock) {
        throw new AppError('Aset tidak ditemukan.', 404);
      }
    }

    const updated = await loans.updateLoanStatus(loanId, status, client);

    if (!updated) {
      throw new AppError('Permohonan peminjaman tidak ditemukan.', 404);
    }

    return formatLoan(updated);
  });
}
