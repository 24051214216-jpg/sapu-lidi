import {
  EVENT_STATUS,
  EVENT_STATUS_LABEL,
} from '../constants/event.js';
import { canViewEvents } from '../policies/agenda.policy.js';
import * as agendaRepository from '../repositories/agenda.repository.js';
import { AppError } from '../utils/app_error.js';

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);

  if (Number.isNaN(date.getTime())) return null;

  return date.toISOString();
}

function toDate(value) {
  return value instanceof Date ? value : new Date(value);
}

/**
 * Status diturunkan dari jadwal karena tabel Event tidak memiliki
 * kolom status: sebelum mulai = AKAN_DATANG, selama rentang waktu =
 * BERLANGSUNG, setelah selesai = SELESAI.
 */
export function deriveEventStatus(row, now = new Date()) {
  const current = toDate(now);
  const start = toDate(row.mulaiAt);
  const end = toDate(row.selesaiAt);

  if (current < start) return EVENT_STATUS.AKAN_DATANG;
  if (current <= end) return EVENT_STATUS.BERLANGSUNG;
  return EVENT_STATUS.SELESAI;
}

export function formatEvent(row, now = new Date()) {
  const status = deriveEventStatus(row, now);
  const hasLocation = row.latitude != null && row.longitude != null;

  return {
    id: row.id,
    judul: row.judul,
    deskripsi: row.deskripsi,
    lokasi: row.lokasi,
    mulaiAt: isoOrNull(row.mulaiAt),
    selesaiAt: isoOrNull(row.selesaiAt),
    latitude: row.latitude ?? null,
    longitude: row.longitude ?? null,
    hasLocation,
    status,
    statusLabel: EVENT_STATUS_LABEL[status] ?? status,
    // Absensi mensyaratkan kegiatan berlangsung dan titik lokasi tercatat.
    isAttendanceOpen: status === EVENT_STATUS.BERLANGSUNG && hasLocation,
    rewardsEligible: row.rewardsEligible === true,
    createdAt: isoOrNull(row.createdAt),
    updatedAt: isoOrNull(row.updatedAt),
  };
}

/** Daftar agenda untuk semua peran terdaftar yang terautentikasi. */
export async function listEvents(
  {
    userId,
    role,
    status = null,
    attendanceOpen = false,
    limit = 50,
    now = new Date(),
  },
  repository = agendaRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canViewEvents(role)) {
    throw new AppError('Peran kamu tidak berhak melihat agenda.', 403);
  }

  const rows = await repository.findEvents({
    status,
    attendanceOpen,
    limit,
    now,
  });

  const events = rows.map((row) => formatEvent(row, now));

  return { events, total: events.length };
}

/** Detail satu kegiatan; kegiatan soft-deleted dianggap tidak ada. */
export async function getEvent(
  { userId, role, eventId, now = new Date() },
  repository = agendaRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canViewEvents(role)) {
    throw new AppError('Peran kamu tidak berhak melihat agenda.', 403);
  }

  const event = await repository.findEventById(eventId);

  if (!event) {
    throw new AppError('Kegiatan tidak ditemukan.', 404);
  }

  return formatEvent(event, now);
}
