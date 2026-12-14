import { pool } from '../config/database.js';
import { EXTERNAL_NEWS_RETENTION_DAYS } from '../constants/external_news.js';

const EXTERNAL_NEWS_COLUMNS = `
  e.id,
  e.sumber,
  e."sumberUrl",
  e.judul,
  e.ringkasan,
  e."gambarUrl",
  e.tautan,
  e.kategori,
  e."terbitPada",
  e."diambilPada"
`;

/**
 * Daftar berita eksternal dari cache, terbaru lebih dahulu.
 * Filter sumber bersifat persis (nama media) dan q mencari judul/ringkasan.
 */
export async function findExternalNews(
  { sumber = null, q = null, limit = 30 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${EXTERNAL_NEWS_COLUMNS}
     FROM public."ExternalNews" e
     WHERE ($1::text IS NULL OR e.sumber = $1)
       AND ($2::text IS NULL
            OR e.judul ILIKE '%' || $2 || '%'
            OR e.ringkasan ILIKE '%' || $2 || '%')
     ORDER BY e."terbitPada" DESC NULLS LAST, e."diambilPada" DESC
     LIMIT $3`,
    [sumber, q, limit],
  );

  return result.rows;
}

/** Waktu pengambilan terakhir; null berarti cache masih kosong. */
export async function latestFetchedAt(client = pool) {
  const result = await client.query(
    `SELECT MAX(e."diambilPada") AS "terakhir"
     FROM public."ExternalNews" e`,
  );

  return result.rows[0]?.terakhir ?? null;
}

/**
 * Menyimpan hasil tarikan RSS. Tautan menjadi kunci deduplikasi sehingga
 * berita yang sama tidak tersimpan ganda saat penyegaran berikutnya.
 */
export async function saveExternalNews(items, client = pool) {
  if (items.length === 0) return 0;

  const result = await client.query(
    `INSERT INTO public."ExternalNews" (
       id, sumber, "sumberUrl", judul, ringkasan, "gambarUrl", tautan,
       kategori, "terbitPada", "diambilPada"
     )
     SELECT gen_random_uuid(), *
     FROM unnest(
       $1::text[], $2::text[], $3::text[], $4::text[], $5::text[],
       $6::text[], $7::text[], $8::timestamptz[], $9::timestamptz[]
     ) AS data(
       sumber, "sumberUrl", judul, ringkasan, "gambarUrl", tautan,
       kategori, "terbitPada", "diambilPada"
     )
     ON CONFLICT (tautan) DO UPDATE
     SET sumber = EXCLUDED.sumber,
         "sumberUrl" = EXCLUDED."sumberUrl",
         judul = EXCLUDED.judul,
         ringkasan = EXCLUDED.ringkasan,
         "gambarUrl" = EXCLUDED."gambarUrl",
         kategori = EXCLUDED.kategori,
         "terbitPada" = EXCLUDED."terbitPada",
         "diambilPada" = EXCLUDED."diambilPada",
         "updatedAt" = CURRENT_TIMESTAMP
     RETURNING id`,
    [
      items.map((item) => item.sumber),
      items.map((item) => item.sumberUrl),
      items.map((item) => item.judul),
      items.map((item) => item.ringkasan ?? null),
      items.map((item) => item.gambarUrl ?? null),
      items.map((item) => item.tautan),
      items.map((item) => item.kategori ?? null),
      items.map((item) => item.terbitPada ?? null),
      items.map((item) => item.diambilPada),
    ],
  );

  return result.rowCount;
}

/** Membuang cache lama; hanya menyentuh tabel cache berita eksternal. */
export async function pruneExternalNews(
  days = EXTERNAL_NEWS_RETENTION_DAYS,
  client = pool,
) {
  const result = await client.query(
    `DELETE FROM public."ExternalNews"
     WHERE "diambilPada" < CURRENT_TIMESTAMP - ($1::int * INTERVAL '1 day')`,
    [days],
  );

  return result.rowCount;
}
