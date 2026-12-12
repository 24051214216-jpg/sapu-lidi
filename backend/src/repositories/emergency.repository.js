import { pool } from '../config/database.js';

const SOS_COLUMNS = `
  s.id,
  s."userId",
  s.kategori,
  s.latitude,
  s.longitude,
  s.status,
  s."createdAt",
  s."updatedAt",
  u.nama AS "namaPelapor",
  u."noHp" AS "noHpPemohon",
  u."blokRumah",
  u."noRumah"
`;

const SOS_FROM = `
  FROM public."SosRequest" s
  JOIN public."User" u ON u.id = s."userId"
`;

/** Riwayat laporan milik satu warga. */
export async function findSosRequestsByUser(
  userId,
  { status = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${SOS_COLUMNS}
     ${SOS_FROM}
     WHERE s."userId" = $1
       AND ($2::text IS NULL OR s.status = $2)
     ORDER BY s."createdAt" DESC
     LIMIT $3`,
    [userId, status, limit],
  );

  return result.rows;
}

/** Seluruh laporan untuk peran yang dapat melihat semua. */
export async function findAllSosRequests(
  { status = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${SOS_COLUMNS}
     ${SOS_FROM}
     WHERE ($1::text IS NULL OR s.status = $1)
     ORDER BY s."createdAt" DESC
     LIMIT $2`,
    [status, limit],
  );

  return result.rows;
}

export async function findSosRequestById(id, client = pool) {
  const result = await client.query(
    `SELECT ${SOS_COLUMNS}
     ${SOS_FROM}
     WHERE s.id = $1
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

export async function createSosRequest(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."SosRequest" (
       id, "userId", kategori, latitude, longitude, status,
       "createdAt", "updatedAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, $4, 'MENUNGGU',
       CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
     )
     RETURNING id`,
    [data.userId, data.kategori, data.latitude, data.longitude],
  );

  return findSosRequestById(result.rows[0].id, client);
}

export async function updateSosRequestStatus(id, status, client = pool) {
  const result = await client.query(
    `UPDATE public."SosRequest"
     SET status = $2,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
     RETURNING id`,
    [id, status],
  );

  if (result.rowCount === 0) return null;

  return findSosRequestById(id, client);
}
