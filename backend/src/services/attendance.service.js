import fs from 'node:fs/promises';

import { resolveAttendancePhotoPath } from '../config/upload.config.js';
import { ATTENDANCE_RADIUS_METERS } from '../constants/attendance.js';
import * as eventRepository from '../repositories/agenda.repository.js';
import * as attendanceRepository from '../repositories/attendance.repository.js';
import * as rewardRepository from '../repositories/reward.repository.js';
import {
  canCreateAttendance,
  canViewAllAttendances,
  canViewAttendancePhoto,
} from '../policies/attendance.policy.js';
import { AppError } from '../utils/app_error.js';
import { haversineMeters } from '../utils/geo_helper.js';

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);

  if (Number.isNaN(date.getTime())) return null;

  return date.toISOString();
}

const defaultStorage = {
  async remove(filename) {
    const absolute = resolveAttendancePhotoPath(filename);
    if (!absolute) return;
    await fs.rm(absolute, { force: true });
  },
};

export function formatAttendance(row) {
  return {
    id: row.id,
    userId: row.userId,
    eventId: row.eventId,
    fotoSelfie: row.fotoSelfie,
    isMocked: row.isMocked === true,
    latitude: row.latitude,
    longitude: row.longitude,
    waktuAbsen: isoOrNull(row.waktuAbsen),
    namaPeserta: row.namaPeserta ?? null,
    noHpPeserta: row.noHpPeserta ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    eventJudul: row.eventJudul ?? null,
    eventLokasi: row.eventLokasi ?? null,
    eventRewardsEligible: row.eventRewardsEligible === true,
  };
}

/**
 * Warga melihat absensinya sendiri; petugas yang berwenang melihat semua.
 */
export async function listAttendances(
  { userId, role, eventId = null, limit = 50 },
  repository = attendanceRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const rows = canViewAllAttendances(role)
    ? await repository.findAllAttendances({ eventId, limit })
    : await repository.findAttendancesByUser(userId, { eventId, limit });

  const attendances = rows.map(formatAttendance);

  return { attendances, total: attendances.length };
}

/**
 * Mencatat absensi. Foto sudah tersimpan di storage privat oleh
 * middleware; bila validasi atau penyimpanan database gagal, berkas
 * foto dihapus kembali. Waktu absensi selalu berasal dari server.
 */
export async function createAttendance(
  { userId, role, input, photo, now = new Date() },
  dependencies = {},
) {
  const attendances =
    dependencies.attendanceRepository ?? attendanceRepository;
  const events = dependencies.eventRepository ?? eventRepository;
  const storage = dependencies.storage ?? defaultStorage;
  const rewards = dependencies.rewards ?? rewardRepository;
  const distance =
    dependencies.distanceFn ?? haversineMeters;

  async function discardPhoto() {
    if (!photo?.filename) return;

    try {
      await storage.remove(photo.filename);
    } catch {
      // Pembersihan best-effort; kegagalan tidak menutupi error utama.
    }
  }

  if (!userId) {
    await discardPhoto();
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canCreateAttendance(role)) {
    await discardPhoto();
    throw new AppError(
      'Hanya warga yang dapat melakukan absensi.',
      403,
    );
  }

  if (!photo?.filename) {
    throw new AppError('Foto selfie wajib dilampirkan.', 400);
  }

  const event = await events.findEventById(input.eventId);

  if (!event) {
    await discardPhoto();
    throw new AppError('Kegiatan tidak ditemukan.', 404);
  }

  if (event.latitude == null || event.longitude == null) {
    await discardPhoto();
    throw new AppError(
      'Absensi tidak dapat dibuka karena titik lokasi kegiatan '
      + 'belum dicatat.',
      409,
    );
  }

  const start = new Date(event.mulaiAt);
  const end = new Date(event.selesaiAt);
  const current = now instanceof Date ? now : new Date(now);

  if (current < start || current > end) {
    await discardPhoto();
    throw new AppError(
      'Absensi hanya dapat dilakukan selama kegiatan berlangsung.',
      409,
    );
  }

  const distanceMeters = distance(
    input.latitude,
    input.longitude,
    Number(event.latitude),
    Number(event.longitude),
  );

  if (!Number.isFinite(distanceMeters) || distanceMeters > ATTENDANCE_RADIUS_METERS) {
    await discardPhoto();
    throw new AppError(
      'Lokasi kamu berada di luar radius kegiatan '
      + `(${ATTENDANCE_RADIUS_METERS} meter). Mendekatlah ke lokasi `
      + 'kegiatan lalu coba lagi.',
      403,
    );
  }

  let created;

  try {
    created = await attendances.createAttendance({
      userId,
      eventId: input.eventId,
      fotoSelfie: photo.filename,
      isMocked: input.isMocked === true,
      latitude: input.latitude,
      longitude: input.longitude,
    });
  } catch (error) {
    await discardPhoto();

    if (error?.code === '23505') {
      throw new AppError(
        'Kamu sudah melakukan absensi untuk kegiatan ini.',
        409,
      );
    }

    throw error;
  }

  if (!created) {
    await discardPhoto();
    throw new AppError('Absensi gagal disimpan. Silakan coba lagi.', 500);
  }

  if (event.rewardsEligible === true) {
    try {
      await rewards.createContribution({
        attendanceId: created.id,
        userId,
        eventId: input.eventId,
      });
    } catch {
      // Absensi tetap sah. Pengajuan Rewards dapat dibuat ulang secara
      // idempotent melalui endpoint Rewards bila penyimpanan awal gagal.
    }
  }

  return {
    ...formatAttendance(created),
    distanceMeters: Math.round(distanceMeters),
  };
}

/**
 * Memastikan peminta berhak membuka foto suatu absensi dan
 * mengembalikan path absolut berkasnya.
 */
export async function getAttendancePhoto(
  { userId, role, attendanceId },
  repository = attendanceRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const attendance = await repository.findAttendanceById(attendanceId);

  if (!attendance) {
    throw new AppError('Absensi tidak ditemukan.', 404);
  }

  if (!canViewAttendancePhoto({
    userId,
    role,
    attendanceUserId: attendance.userId,
  })) {
    throw new AppError(
      'Kamu tidak berhak melihat foto absensi ini.',
      403,
    );
  }

  const absolutePath = resolveAttendancePhotoPath(attendance.fotoSelfie);

  if (!absolutePath) {
    throw new AppError('Foto absensi tidak ditemukan.', 404);
  }

  return {
    attendance: formatAttendance(attendance),
    filePath: absolutePath,
  };
}
