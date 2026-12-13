import { pool } from '../config/database.js';

/**
 * Ringkasan kas lingkungan dari tabel CashLedger.
 * Data yang sudah dihapus (soft delete) tidak dihitung.
 */
export async function getCashSummary(client = pool) {
  const result = await client.query(
    `SELECT
       COALESCE(SUM(CASE WHEN tipe = 'MASUK' THEN jumlah ELSE 0 END), 0) AS "totalMasuk",
       COALESCE(SUM(CASE WHEN tipe = 'KELUAR' THEN jumlah ELSE 0 END), 0) AS "totalKeluar"
     FROM public."CashLedger"
     WHERE "deletedAt" IS NULL`,
  );

  const row = result.rows[0] ?? {};
  const totalMasuk = Number(row.totalMasuk ?? 0);
  const totalKeluar = Number(row.totalKeluar ?? 0);

  return {
    totalMasuk,
    totalKeluar,
    saldo: totalMasuk - totalKeluar,
  };
}

/** Tagihan iuran milik satu warga, terbaru lebih dulu. */
export async function findInvoicesByUser(userId, limit = 12, client = pool) {
  const result = await client.query(
    `SELECT id, bulan, tahun, "totalTagihan", status, "createdAt", "updatedAt"
     FROM public."Invoice"
     WHERE "userId" = $1
       AND "deletedAt" IS NULL
     ORDER BY tahun DESC, bulan DESC, "createdAt" DESC
     LIMIT $2`,
    [userId, limit],
  );

  return result.rows;
}

/** Riwayat pembayaran milik satu warga beserta periode tagihannya. */
export async function findPaymentsByUser(userId, limit = 6, client = pool) {
  const result = await client.query(
    `SELECT
       p.id,
       p."invoiceId",
       p.jumlah,
       p.status,
       p."createdAt",
       i.bulan,
       i.tahun
     FROM public."Payment" p
     JOIN public."Invoice" i ON i.id = p."invoiceId"
     WHERE p."userId" = $1
       AND p."deletedAt" IS NULL
     ORDER BY p."createdAt" DESC
     LIMIT $2`,
    [userId, limit],
  );

  return result.rows;
}

/** Tagihan berdasarkan ID; dipakai untuk pembayaran dan verifikasi. */
export async function findInvoiceById(id, client = pool) {
  const result = await client.query(
    `SELECT id, "userId", bulan, tahun, "totalTagihan", status,
            "createdAt", "updatedAt"
     FROM public."Invoice"
     WHERE id = $1 AND "deletedAt" IS NULL
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

/** Mengunci baris tagihan di dalam transaksi pemanggil. */
export async function findInvoiceByIdForUpdate(id, client = pool) {
  const result = await client.query(
    `SELECT id, "userId", bulan, tahun, "totalTagihan", status,
            "createdAt", "updatedAt"
     FROM public."Invoice"
     WHERE id = $1 AND "deletedAt" IS NULL
     FOR UPDATE
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

export async function updateInvoiceStatus(id, status, client = pool) {
  const result = await client.query(
    `UPDATE public."Invoice"
     SET status = $2, "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1 AND "deletedAt" IS NULL
     RETURNING id`,
    [id, status],
  );

  return result.rowCount > 0;
}

/** Mencatat mutasi kas dari pembayaran yang diterima pengurus. */
export async function insertCashEntry(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."CashLedger" (
       id, tanggal, jumlah, keterangan, tipe, "createdAt"
     )
     VALUES (gen_random_uuid(), CURRENT_TIMESTAMP, $1, $2, $3, CURRENT_TIMESTAMP)
     RETURNING id`,
    [data.jumlah, data.keterangan, data.tipe],
  );

  return result.rows[0]?.id ?? null;
}

/** Entri buku kas terbaru lebih dulu, untuk laporan PDF. */
export async function findCashEntries(limit = 200, client = pool) {
  const result = await client.query(
    `SELECT id, tanggal, jumlah, keterangan, tipe
     FROM public."CashLedger"
     WHERE "deletedAt" IS NULL
     ORDER BY tanggal DESC, "createdAt" DESC
     LIMIT $1`,
    [limit],
  );

  return result.rows;
}

/**
 * Kontak pengurus aktif berdasarkan peran yang diberikan, terurut
 * berdasarkan urutan peran pada parameter.
 */
export async function findContactsByRoles(roles, client = pool) {
  if (!roles || roles.length === 0) return [];

  const result = await client.query(
    `SELECT id, nama, "noHp", role, "blokRumah", "noRumah"
     FROM public."User"
     WHERE role::text = ANY($1::text[])
       AND status = 'AKTIF'
       AND "deletedAt" IS NULL
     ORDER BY array_position($1::text[], role::text), nama ASC`,
    [roles],
  );

  return result.rows;
}
