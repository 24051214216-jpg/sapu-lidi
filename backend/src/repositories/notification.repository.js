import { pool } from '../config/database.js';

const NOTIFICATION_COLUMNS = `
  n.id,
  n."userId",
  n.judul,
  n.pesan,
  n."isRead",
  n."createdAt"
`;

/** Daftar notifikasi milik satu pengguna. */
export async function findNotificationsByUser(
  userId,
  { unreadOnly = false, limit = 50, offset = 0 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${NOTIFICATION_COLUMNS}
     FROM public."Notification" n
     WHERE n."userId" = $1
       AND ($2 = false OR n."isRead" = false)
     ORDER BY n."createdAt" DESC
     LIMIT $3 OFFSET $4`,
    [userId, unreadOnly, limit, offset],
  );

  return result.rows;
}

export async function countNotificationsByUser(userId, client = pool) {
  const result = await client.query(
    `SELECT COUNT(*)::int AS total,
            COUNT(*) FILTER (WHERE "isRead" = false)::int AS unread
     FROM public."Notification"
     WHERE "userId" = $1`,
    [userId],
  );

  return result.rows[0];
}

export async function findNotificationByIdForUser(
  id,
  userId,
  client = pool,
) {
  const result = await client.query(
    `SELECT ${NOTIFICATION_COLUMNS}
     FROM public."Notification" n
     WHERE n.id = $1
       AND n."userId" = $2
     LIMIT 1`,
    [id, userId],
  );

  return result.rows[0] || null;
}

export async function createNotification(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."Notification" (
       id, "userId", judul, pesan, "isRead", "createdAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, false, CURRENT_TIMESTAMP
     )
     RETURNING id`,
    [data.userId, data.judul, data.pesan],
  );

  return findNotificationByIdForUser(result.rows[0].id, data.userId, client);
}

export async function markNotificationRead(id, userId, client = pool) {
  const result = await client.query(
    `UPDATE public."Notification"
     SET "isRead" = true
     WHERE id = $1
       AND "userId" = $2
     RETURNING id`,
    [id, userId],
  );

  if (result.rowCount === 0) return null;

  return findNotificationByIdForUser(id, userId, client);
}

export async function markAllNotificationsRead(userId, client = pool) {
  const result = await client.query(
    `UPDATE public."Notification"
     SET "isRead" = true
     WHERE "userId" = $1
       AND "isRead" = false`,
    [userId],
  );

  return result.rowCount;
}
