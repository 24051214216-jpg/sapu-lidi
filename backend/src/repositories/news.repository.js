import { pool } from '../config/database.js';

const NEWS_COLUMNS = `
  n.id,
  n."authorId",
  n.judul,
  n.konten,
  n.kategori,
  n."gambarUrl",
  n.status,
  n."createdAt",
  n."updatedAt",
  u.nama AS "namaPenulis",
  u."blokRumah",
  u."noRumah"
`;

const NEWS_FROM = `
  FROM public."News" n
  JOIN public."User" u ON u.id = n."authorId"
`;

/**
 * Daftar berita berdasarkan status yang diizinkan, kategori,
 * cakupan (daftar kategori), dan kata pencarian.
 */
export async function findNews(
  {
    kategori = null,
    scopeCategories = null,
    q = null,
    statuses = null,
    limit = 50,
  } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${NEWS_COLUMNS}
     ${NEWS_FROM}
     WHERE n."deletedAt" IS NULL
       AND ($1::text[] IS NULL OR n.status = ANY($1::text[]))
       AND ($2::text IS NULL OR n.kategori = $2)
       AND ($3::text[] IS NULL OR n.kategori = ANY($3::text[]))
       AND ($4::text IS NULL
            OR n.judul ILIKE '%' || $4 || '%'
            OR n.konten ILIKE '%' || $4 || '%')
     ORDER BY n."createdAt" DESC
     LIMIT $5`,
    [statuses, kategori, scopeCategories, q, limit],
  );

  return result.rows;
}

export async function findNewsById(id, client = pool) {
  const result = await client.query(
    `SELECT ${NEWS_COLUMNS}
     ${NEWS_FROM}
     WHERE n.id = $1
       AND n."deletedAt" IS NULL
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

export async function createNews(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."News" (
       id, "authorId", judul, konten, kategori, "gambarUrl", status,
       "createdAt", "updatedAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, $4, $5, $6,
       CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
     )
     RETURNING id`,
    [
      data.authorId,
      data.judul,
      data.konten,
      data.kategori,
      data.gambarUrl ?? null,
      data.status,
    ],
  );

  return findNewsById(result.rows[0].id, client);
}

export async function updateNews(id, data, client = pool) {
  const result = await client.query(
    `UPDATE public."News"
     SET judul = COALESCE($2, judul),
         konten = COALESCE($3, konten),
         kategori = COALESCE($4, kategori),
         "gambarUrl" = COALESCE($5, "gambarUrl"),
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
     RETURNING id`,
    [
      id,
      data.judul ?? null,
      data.konten ?? null,
      data.kategori ?? null,
      data.gambarUrl ?? null,
    ],
  );

  if (result.rowCount === 0) return null;

  return findNewsById(id, client);
}

export async function updateNewsStatus(id, status, client = pool) {
  const result = await client.query(
    `UPDATE public."News"
     SET status = $2,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
     RETURNING id`,
    [id, status],
  );

  if (result.rowCount === 0) return null;

  return findNewsById(id, client);
}

export async function softDeleteNews(id, client = pool) {
  const result = await client.query(
    `UPDATE public."News"
     SET "deletedAt" = CURRENT_TIMESTAMP,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
     RETURNING id`,
    [id],
  );

  return result.rowCount > 0;
}
