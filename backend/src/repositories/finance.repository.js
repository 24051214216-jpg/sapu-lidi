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
