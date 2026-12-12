import { pool } from '../config/database.js';

const ASSET_COLUMNS = `
  a.id,
  a."namaAset",
  a.kategori,
  a.kondisi,
  a."stokTotal",
  a."stokTersedia",
  a."createdAt",
  a."updatedAt"
`;

/** Katalog aset aktif. Stok tersedia adalah sumber tunggal ketersediaan. */
export async function findAllAssets(
  { kategori = null, limit = 100 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${ASSET_COLUMNS}
     FROM public."Asset" a
     WHERE a."deletedAt" IS NULL
       AND ($1::text IS NULL OR a.kategori = $1)
     ORDER BY a.kategori ASC, a."namaAset" ASC
     LIMIT $2`,
    [kategori, limit],
  );

  return result.rows;
}

export async function findAssetById(id, client = pool) {
  const result = await client.query(
    `SELECT ${ASSET_COLUMNS}
     FROM public."Asset" a
     WHERE a.id = $1
       AND a."deletedAt" IS NULL
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

/** Mengunci baris aset selama transaksi persetujuan/pengembalian. */
export async function findAssetForUpdate(id, client) {
  const result = await client.query(
    `SELECT ${ASSET_COLUMNS}
     FROM public."Asset" a
     WHERE a.id = $1
       AND a."deletedAt" IS NULL
     FOR UPDATE`,
    [id],
  );

  return result.rows[0] || null;
}

/** Mengurangi stok tersedia dengan penjagaan agar tidak negatif. */
export async function decrementAvailableStock(id, amount, client) {
  const result = await client.query(
    `UPDATE public."Asset"
     SET "stokTersedia" = "stokTersedia" - $2,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
       AND "stokTersedia" >= $2
     RETURNING "stokTersedia", "stokTotal"`,
    [id, amount],
  );

  return result.rows[0] || null;
}

/** Mengembalikan stok tanpa melebihi stok total. */
export async function incrementAvailableStock(id, amount, client) {
  const result = await client.query(
    `UPDATE public."Asset"
     SET "stokTersedia" = LEAST("stokTotal", "stokTersedia" + $2),
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
     RETURNING "stokTersedia", "stokTotal"`,
    [id, amount],
  );

  return result.rows[0] || null;
}
