import { pool } from '../config/database.js';

const GUEST_COLUMNS = `
  g.id,
  g."userId",
  g."namaTamu",
  g."nikTamu",
  g.hubungan,
  g."tglMulai",
  g."tglSelesai",
  g.status,
  g."createdAt",
  u.nama AS "namaPelapor",
  u."blokRumah",
  u."noRumah"
`;

const GUEST_FROM = `
  FROM public."Guest" g
  JOIN public."User" u ON u.id = g."userId"
`;

/** Daftar tamu milik satu warga. */
export async function findGuestsByUser(
  userId,
  { status = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${GUEST_COLUMNS}
     ${GUEST_FROM}
     WHERE g."deletedAt" IS NULL
       AND g."userId" = $1
       AND ($2::text IS NULL OR g.status = $2)
     ORDER BY g."createdAt" DESC
     LIMIT $3`,
    [userId, status, limit],
  );

  return result.rows;
}

/** Daftar seluruh tamu untuk pengurus dan petugas keamanan. */
export async function findAllGuests(
  { status = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${GUEST_COLUMNS}
     ${GUEST_FROM}
     WHERE g."deletedAt" IS NULL
       AND ($1::text IS NULL OR g.status = $1)
     ORDER BY g."createdAt" DESC
     LIMIT $2`,
    [status, limit],
  );

  return result.rows;
}

export async function findGuestById(id, client = pool) {
  const result = await client.query(
    `SELECT ${GUEST_COLUMNS}
     ${GUEST_FROM}
     WHERE g.id = $1
       AND g."deletedAt" IS NULL
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

export async function createGuest(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."Guest" (
       id, "userId", "namaTamu", "nikTamu", hubungan,
       "tglMulai", "tglSelesai", status, "createdAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, $4, $5, $6, 'MENGINAP',
       CURRENT_TIMESTAMP
     )
     RETURNING id`,
    [
      data.userId,
      data.namaTamu,
      data.nikTamu,
      data.hubungan,
      data.tglMulai,
      data.tglSelesai,
    ],
  );

  return findGuestById(result.rows[0].id, client);
}

export async function updateGuestStatus(id, status, client = pool) {
  const result = await client.query(
    `UPDATE public."Guest"
     SET status = $2
     WHERE id = $1
       AND "deletedAt" IS NULL
     RETURNING id`,
    [id, status],
  );

  if (result.rowCount === 0) return null;

  return findGuestById(id, client);
}
