import { pool } from '../config/database.js';

const LETTER_COLUMNS = `
  l.id,
  l."userId",
  l."jenisSurat",
  l.keperluan,
  l.status,
  l."qrToken",
  l."filePdf",
  l."createdAt",
  l."updatedAt",
  u.nama AS "namaPemohon",
  u."noHp" AS "noHpPemohon",
  u."blokRumah",
  u."noRumah"
`;

const LETTER_FROM = `
  FROM public."Letter" l
  JOIN public."User" u ON u.id = l."userId"
`;

/** Riwayat pengajuan milik satu warga. */
export async function findLettersByUser(
  userId,
  { status = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${LETTER_COLUMNS}
     ${LETTER_FROM}
     WHERE l."deletedAt" IS NULL
       AND l."userId" = $1
       AND ($2::text IS NULL OR l.status = $2)
     ORDER BY l."createdAt" DESC
     LIMIT $3`,
    [userId, status, limit],
  );

  return result.rows;
}

/** Seluruh pengajuan untuk Ketua RT dan Koordinator. */
export async function findAllLetters(
  { status = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${LETTER_COLUMNS}
     ${LETTER_FROM}
     WHERE l."deletedAt" IS NULL
       AND ($1::text IS NULL OR l.status = $1)
     ORDER BY l."createdAt" DESC
     LIMIT $2`,
    [status, limit],
  );

  return result.rows;
}

export async function findLetterById(id, client = pool) {
  const result = await client.query(
    `SELECT ${LETTER_COLUMNS}
     ${LETTER_FROM}
     WHERE l.id = $1
       AND l."deletedAt" IS NULL
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

export async function createLetter(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."Letter" (
       id, "userId", "jenisSurat", keperluan, status,
       "createdAt", "updatedAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, 'PENDING',
       CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
     )
     RETURNING id`,
    [data.userId, data.jenisSurat, data.keperluan],
  );

  return findLetterById(result.rows[0].id, client);
}

export async function updateLetterStatus(id, status, client = pool) {
  const result = await client.query(
    `UPDATE public."Letter"
     SET status = $2,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
     RETURNING id`,
    [id, status],
  );

  if (result.rowCount === 0) return null;

  return findLetterById(id, client);
}

/** Menyimpan token QR dan nama berkas PDF surat resmi yang diterbitkan. */
export async function updateLetterIssuance(id, qrToken, filePdf, client = pool) {
  const result = await client.query(
    `UPDATE public."Letter"
     SET "qrToken" = $2,
         "filePdf" = $3,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
     RETURNING id`,
    [id, qrToken, filePdf],
  );

  if (result.rowCount === 0) return null;

  return findLetterById(id, client);
}

/** Mencari surat resmi berdasarkan token QR untuk verifikasi. */
export async function findLetterByQrToken(qrToken, client = pool) {
  const result = await client.query(
    `SELECT ${LETTER_COLUMNS}
     ${LETTER_FROM}
     WHERE l."qrToken" = $1
       AND l."deletedAt" IS NULL
     LIMIT 1`,
    [qrToken],
  );

  return result.rows[0] || null;
}
