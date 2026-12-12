import { pool } from '../config/database.js';

const LOAN_COLUMNS = `
  l.id,
  l."assetId",
  l."userId",
  l."jumlahPinjam",
  l."tanggalMulai",
  l."tanggalSelesai",
  l.status,
  l."createdAt",
  l."updatedAt",
  a."namaAset" AS "namaAset",
  a.kategori AS kategori,
  u.nama AS "namaPemohon",
  u."noHp" AS "noHpPemohon",
  u."blokRumah",
  u."noRumah"
`;

const LOAN_FROM = `
  FROM public."AssetLoan" l
  JOIN public."Asset" a ON a.id = l."assetId"
  JOIN public."User" u ON u.id = l."userId"
`;

export async function findLoansByUser(
  userId,
  { status = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${LOAN_COLUMNS}
     ${LOAN_FROM}
     WHERE l."deletedAt" IS NULL
       AND l."userId" = $1
       AND ($2::text IS NULL OR l.status = $2)
     ORDER BY l."createdAt" DESC
     LIMIT $3`,
    [userId, status, limit],
  );

  return result.rows;
}

export async function findAllLoans(
  { status = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${LOAN_COLUMNS}
     ${LOAN_FROM}
     WHERE l."deletedAt" IS NULL
       AND ($1::text IS NULL OR l.status = $1)
     ORDER BY l."createdAt" DESC
     LIMIT $2`,
    [status, limit],
  );

  return result.rows;
}

export async function findLoanById(id, client = pool) {
  const result = await client.query(
    `SELECT ${LOAN_COLUMNS}
     ${LOAN_FROM}
     WHERE l.id = $1
       AND l."deletedAt" IS NULL
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

/** Mengunci satu permohonan agar dua pengurus tidak memproses bersamaan. */
export async function findLoanForUpdate(id, client) {
  const result = await client.query(
    `SELECT ${LOAN_COLUMNS}
     ${LOAN_FROM}
     WHERE l.id = $1
       AND l."deletedAt" IS NULL
     FOR UPDATE OF l`,
    [id],
  );

  return result.rows[0] || null;
}

export async function createLoan(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."AssetLoan" (
       id, "assetId", "userId", "jumlahPinjam",
       "tanggalMulai", "tanggalSelesai", status,
       "createdAt", "updatedAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3,
       $4::date, $5::date, 'DIAJUKAN',
       CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
     )
     RETURNING id`,
    [
      data.assetId,
      data.userId,
      data.jumlahPinjam,
      data.tanggalMulai,
      data.tanggalSelesai,
    ],
  );

  return findLoanById(result.rows[0].id, client);
}

export async function updateLoanStatus(id, status, client = pool) {
  const result = await client.query(
    `UPDATE public."AssetLoan"
     SET status = $2,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
     RETURNING id`,
    [id, status],
  );

  if (result.rowCount === 0) return null;

  return findLoanById(id, client);
}
