import { canAccessNotification } from '../policies/notification.policy.js';
import * as notificationRepository from '../repositories/notification.repository.js';
import { AppError } from '../utils/app_error.js';

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);

  if (Number.isNaN(date.getTime())) return null;

  return date.toISOString();
}

export function formatNotification(row) {
  return {
    id: row.id,
    userId: row.userId,
    judul: row.judul,
    pesan: row.pesan,
    isRead: row.isRead === true,
    createdAt: isoOrNull(row.createdAt),
  };
}

/**
 * Membuat notifikasi untuk pengguna tertentu.
 * Fungsi internal untuk modul lain; tidak terekspos sebagai endpoint.
 */
export async function createNotification(
  { userId, judul, pesan },
  repository = notificationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tujuan tidak valid.', 400);
  }

  const notification = await repository.createNotification({
    userId,
    judul,
    pesan,
  });

  return formatNotification(notification);
}

/** Daftar notifikasi milik pengguna yang sedang login. */
export async function listNotifications(
  { userId, unreadOnly = false, limit = 50, offset = 0 },
  repository = notificationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const [rows, counts] = await Promise.all([
    repository.findNotificationsByUser(userId, {
      unreadOnly,
      limit,
      offset,
    }),
    repository.countNotificationsByUser(userId),
  ]);

  const notifications = rows.map(formatNotification);

  return {
    notifications,
    total: Number(counts?.total ?? notifications.length),
    unreadCount: Number(counts?.unread ?? 0),
  };
}

/** Jumlah notifikasi yang belum dibaca milik pengguna yang sedang login. */
export async function getUnreadCount(
  { userId },
  repository = notificationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const counts = await repository.countNotificationsByUser(userId);

  return { unreadCount: Number(counts?.unread ?? 0) };
}

/** Menandai satu notifikasi sebagai dibaca; hanya pemiliknya yang boleh. */
export async function markNotificationRead(
  { userId, notificationId },
  repository = notificationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const existing = await repository.findNotificationByIdForUser(
    notificationId,
    userId,
  );

  // Notifikasi milik orang lain diperlakukan tidak ditemukan.
  if (!existing || !canAccessNotification({
    userId,
    notificationUserId: existing.userId,
  })) {
    throw new AppError('Notifikasi tidak ditemukan.', 404);
  }

  if (existing.isRead === true) {
    return formatNotification(existing);
  }

  const updated = await repository.markNotificationRead(
    notificationId,
    userId,
  );

  if (!updated) {
    throw new AppError('Notifikasi tidak ditemukan.', 404);
  }

  return formatNotification(updated);
}

/** Menandai seluruh notifikasi pengguna sebagai dibaca. */
export async function markAllNotificationsRead(
  { userId },
  repository = notificationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const updatedCount =
    await repository.markAllNotificationsRead(userId);

  return { updatedCount };
}
