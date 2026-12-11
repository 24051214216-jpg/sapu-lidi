import { AppError } from '../utils/app_error.js';
import * as guestRepository from '../repositories/guest.repository.js';

export const GUEST_STATUS = Object.freeze({
  MENGINAP: 'MENGINAP',
  SELESAI: 'SELESAI',
});

const STATUS_LABEL = Object.freeze({
  MENGINAP: 'Menginap',
  SELESAI: 'Selesai',
});

// Peran yang boleh melihat seluruh buku tamu dan menandai tamu selesai.
const STAFF_ROLES = Object.freeze([
  'KETUA_RT',
  'KOORDINATOR',
  'PETUGAS_KEAMANAN',
]);

function isStaff(role) {
  return STAFF_ROLES.includes(role);
}

function formatDateOnly(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);

  if (Number.isNaN(date.getTime())) return null;

  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');

  return `${year}-${month}-${day}`;
}

function countDays(start, end) {
  const startDate = start instanceof Date ? start : new Date(start);
  const endDate = end instanceof Date ? end : new Date(end);
  const days = Math.round(
    (endDate.getTime() - startDate.getTime()) / (24 * 60 * 60 * 1000),
  );

  return days > 0 ? days : 1;
}

/** NIK disamarkan karena daftar tamu dapat dibaca petugas lain. */
export function maskNik(nik) {
  const value = String(nik ?? '');

  if (value.length < 8) {
    return '*'.repeat(value.length);
  }

  return `${value.slice(0, 4)}${'*'.repeat(value.length - 8)}${value.slice(-4)}`;
}

export function formatGuest(row) {
  const status = row.status ?? GUEST_STATUS.MENGINAP;

  return {
    id: row.id,
    userId: row.userId,
    namaTamu: row.namaTamu,
    nikTamuMasked: maskNik(row.nikTamu),
    hubungan: row.hubungan,
    tglMulai: formatDateOnly(row.tglMulai),
    tglSelesai: formatDateOnly(row.tglSelesai),
    status,
    statusLabel: STATUS_LABEL[status] ?? status,
    isActive: status === GUEST_STATUS.MENGINAP,
    durasi: countDays(row.tglMulai, row.tglSelesai),
    namaPelapor: row.namaPelapor ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    createdAt: row.createdAt instanceof Date
      ? row.createdAt.toISOString()
      : row.createdAt,
  };
}

/**
 * Warga hanya melihat tamunya sendiri; pengurus dan petugas keamanan
 * melihat seluruh laporan.
 */
export async function listGuests(
  { userId, role, status = null, limit = 50 },
  repository = guestRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const rows = isStaff(role)
    ? await repository.findAllGuests({ status, limit })
    : await repository.findGuestsByUser(userId, { status, limit });

  const guests = rows.map(formatGuest);

  return { guests, total: guests.length };
}

/** Hanya warga yang boleh mencatat tamu untuk rumahnya sendiri. */
export async function createGuestReport(
  { userId, role, input },
  repository = guestRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (role !== 'WARGA') {
    throw new AppError(
      'Hanya warga yang dapat mencatat laporan tamu.',
      403,
    );
  }

  const guest = await repository.createGuest({
    userId,
    namaTamu: input.namaTamu,
    nikTamu: input.nikTamu,
    hubungan: input.hubungan,
    tglMulai: input.tglMulai,
    tglSelesai: input.tglSelesai,
  });

  return formatGuest(guest);
}

/** Pemilik atau petugas dapat menandai kunjungan selesai. */
export async function checkoutGuest(
  { userId, role, guestId },
  repository = guestRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const guest = await repository.findGuestById(guestId);

  if (!guest) {
    throw new AppError('Data tamu tidak ditemukan.', 404);
  }

  if (guest.userId !== userId && !isStaff(role)) {
    throw new AppError('Kamu tidak berhak mengubah data tamu ini.', 403);
  }

  if (guest.status === GUEST_STATUS.SELESAI) {
    throw new AppError('Kunjungan tamu ini sudah ditandai selesai.', 409);
  }

  const updated = await repository.updateGuestStatus(
    guestId,
    GUEST_STATUS.SELESAI,
  );

  if (!updated) {
    throw new AppError('Data tamu tidak ditemukan.', 404);
  }

  return formatGuest(updated);
}
