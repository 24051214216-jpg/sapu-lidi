import { pool } from '../config/database.js';

function aspirationColumns(viewerParam) {
  return `
  a.id,
  a."userId",
  a.judul,
  a.isi,
  a.kategori,
  a.status,
  a."gambarUrl",
  a."gambarCaption",
  a.tanggapan,
  a."tanggapanOleh",
  a."createdAt",
  a."updatedAt",
  u.nama AS "namaPengaju",
  u."blokRumah",
  u."noRumah",
  (
    SELECT COUNT(*)::int
    FROM public."AspirationSupport" s
    WHERE s."aspirationId" = a.id
  ) AS "supportCount",
  (
    SELECT COUNT(*)::int
    FROM public."AspirationComment" c
    WHERE c."aspirationId" = a.id
  ) AS "commentCount",
  EXISTS (
    SELECT 1
    FROM public."AspirationSupport" vs
    WHERE vs."aspirationId" = a.id
      AND vs."userId" = ${viewerParam}
  ) AS "viewerSupported"
`;
}

const ASPIRATION_FROM = `
  FROM public."Aspiration" a
  JOIN public."User" u ON u.id = a."userId"
`;

export async function findAspirations(
  {
    viewerUserId,
    kategori = null,
    status = null,
    q = null,
    mineOnly = false,
    limit = 50,
    offset = 0,
  },
  client = pool,
) {
  const result = await client.query(
    `SELECT ${aspirationColumns('$1')}
     ${ASPIRATION_FROM}
     WHERE a."deletedAt" IS NULL
       AND ($2::text IS NULL OR a.kategori = $2)
       AND ($3::text IS NULL OR a.status = $3)
       AND ($4 = false OR a."userId" = $1)
       AND ($5::text IS NULL
            OR a.judul ILIKE '%' || $5 || '%'
            OR a.isi ILIKE '%' || $5 || '%')
     ORDER BY a."createdAt" DESC
     LIMIT $6 OFFSET $7`,
    [viewerUserId, kategori, status, mineOnly, q, limit, offset],
  );

  return result.rows;
}

export async function countAspirations(client = pool) {
  const result = await client.query(
    `SELECT
       COUNT(*)::int AS total,
       COUNT(*) FILTER (WHERE status = 'DIPROSES')::int AS diproses,
       COUNT(*) FILTER (WHERE status = 'SELESAI')::int AS selesai
     FROM public."Aspiration"
     WHERE "deletedAt" IS NULL`,
  );

  return result.rows[0];
}

export async function findAspirationById(
  id,
  viewerUserId,
  client = pool,
) {
  const result = await client.query(
    `SELECT ${aspirationColumns('$2')}
     ${ASPIRATION_FROM}
     WHERE a.id = $1
       AND a."deletedAt" IS NULL
     LIMIT 1`,
    [id, viewerUserId],
  );

  return result.rows[0] || null;
}

export async function findAspirationForUpdate(id, client = pool) {
  const result = await client.query(
    `SELECT a.id, a."userId", a.judul, a.isi, a.kategori, a.status,
            a."gambarUrl", a."gambarCaption", a.tanggapan,
            a."tanggapanOleh", a."createdAt", a."updatedAt"
     FROM public."Aspiration" a
     WHERE a.id = $1
       AND a."deletedAt" IS NULL
     FOR UPDATE`,
    [id],
  );

  return result.rows[0] || null;
}

export async function createAspiration(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."Aspiration" (
       id, "userId", judul, isi, kategori, status,
       "gambarUrl", "gambarCaption", "createdAt", "updatedAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, $4, 'DIAJUKAN', $5, $6,
       CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
     )
     RETURNING id`,
    [
      data.userId,
      data.judul,
      data.isi,
      data.kategori,
      data.gambarUrl ?? null,
      data.gambarCaption ?? null,
    ],
  );

  return findAspirationById(result.rows[0].id, data.userId, client);
}

export async function updateAspiration(id, data, viewerUserId, client = pool) {
  const result = await client.query(
    `UPDATE public."Aspiration" a
     SET judul = COALESCE($2, a.judul),
         isi = COALESCE($3, a.isi),
         kategori = COALESCE($4, a.kategori),
         "gambarUrl" = COALESCE($5, a."gambarUrl"),
         "gambarCaption" = COALESCE($6, a."gambarCaption"),
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE a.id = $1
       AND a."deletedAt" IS NULL
     RETURNING a.id`,
    [
      id,
      data.judul ?? null,
      data.isi ?? null,
      data.kategori ?? null,
      data.gambarUrl ?? null,
      data.gambarCaption ?? null,
    ],
  );

  if (result.rowCount === 0) return null;

  return findAspirationById(id, viewerUserId, client);
}

export async function softDeleteAspiration(id, client = pool) {
  const result = await client.query(
    `UPDATE public."Aspiration"
     SET "deletedAt" = CURRENT_TIMESTAMP,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
     RETURNING id`,
    [id],
  );

  return result.rowCount > 0;
}

export async function findSupport(aspirationId, userId, client = pool) {
  const result = await client.query(
    `SELECT id
     FROM public."AspirationSupport"
     WHERE "aspirationId" = $1 AND "userId" = $2
     LIMIT 1`,
    [aspirationId, userId],
  );

  return result.rows[0] || null;
}

export async function addSupport(aspirationId, userId, client = pool) {
  await client.query(
    `INSERT INTO public."AspirationSupport" (
       id, "aspirationId", "userId", "createdAt"
     )
     VALUES (gen_random_uuid(), $1, $2, CURRENT_TIMESTAMP)`,
    [aspirationId, userId],
  );
}

export async function removeSupport(aspirationId, userId, client = pool) {
  const result = await client.query(
    `DELETE FROM public."AspirationSupport"
     WHERE "aspirationId" = $1 AND "userId" = $2`,
    [aspirationId, userId],
  );

  return result.rowCount > 0;
}

export async function findCommentsByAspiration(
  aspirationId,
  { limit = 100 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT c.id, c."aspirationId", c."userId", c.isi, c."createdAt",
            u.nama AS "namaKomentator", u."blokRumah", u."noRumah"
     FROM public."AspirationComment" c
     JOIN public."User" u ON u.id = c."userId"
     WHERE c."aspirationId" = $1
     ORDER BY c."createdAt" ASC
     LIMIT $2`,
    [aspirationId, limit],
  );

  return result.rows;
}

export async function createComment(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."AspirationComment" (
       id, "aspirationId", "userId", isi, "createdAt"
     )
     VALUES (gen_random_uuid(), $1, $2, $3, CURRENT_TIMESTAMP)
     RETURNING id`,
    [data.aspirationId, data.userId, data.isi],
  );

  const commentResult = await client.query(
    `SELECT c.id, c."aspirationId", c."userId", c.isi, c."createdAt",
            u.nama AS "namaKomentator", u."blokRumah", u."noRumah"
     FROM public."AspirationComment" c
     JOIN public."User" u ON u.id = c."userId"
     WHERE c.id = $1
     LIMIT 1`,
    [result.rows[0].id],
  );

  return commentResult.rows[0] || null;
}

export async function insertStatusHistory(data, client = pool) {
  await client.query(
    `INSERT INTO public."AspirationStatusHistory" (
       id, "aspirationId", "fromStatus", "toStatus", "changedBy", alasan,
       "createdAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, $4, $5, CURRENT_TIMESTAMP
     )`,
    [
      data.aspirationId,
      data.fromStatus ?? null,
      data.toStatus,
      data.changedBy,
      data.alasan ?? null,
    ],
  );
}

export async function findStatusHistory(aspirationId, client = pool) {
  const result = await client.query(
    `SELECT h.id, h."aspirationId", h."fromStatus", h."toStatus",
            h."changedBy", h.alasan, h."createdAt",
            u.nama AS "namaPetugas"
     FROM public."AspirationStatusHistory" h
     JOIN public."User" u ON u.id = h."changedBy"
     WHERE h."aspirationId" = $1
     ORDER BY h."createdAt" DESC`,
    [aspirationId],
  );

  return result.rows;
}

export async function updateAspirationStatus(
  id,
  status,
  { tanggapan, tanggapanOleh } = {},
  client = pool,
) {
  const result = await client.query(
    `UPDATE public."Aspiration" a
     SET status = $2,
         tanggapan = COALESCE($3, a.tanggapan),
         "tanggapanOleh" = COALESCE($4, a."tanggapanOleh"),
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE a.id = $1
       AND a."deletedAt" IS NULL
     RETURNING a.id`,
    [id, status, tanggapan ?? null, tanggapanOleh ?? null],
  );

  if (result.rowCount === 0) return null;

  return findAspirationById(id, null, client);
}
