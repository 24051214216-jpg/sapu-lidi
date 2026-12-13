import { pool } from '../config/database.js';

const PAYMENT_SELECT = `
  SELECT
    p.id,
    p."invoiceId",
    p."userId",
    p.jumlah,
    p.status,
    p."buktiTransfer",
    p."createdAt",
    i.bulan,
    i.tahun,
    i."totalTagihan",
    i.status AS "invoiceStatus",
    u.nama AS "namaPembayar",
    u."blokRumah",
    u."noRumah"
  FROM public."Payment" p
  JOIN public."Invoice" i ON i.id = p."invoiceId"
  JOIN public."User" u ON u.id = p."userId"
`;

/** Membuat pembayaran baru. Dipakai di dalam transaksi pemanggil. */
export async function createPayment(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."Payment" (
       id, "invoiceId", "userId", jumlah, status, "buktiTransfer", "createdAt"
     )
     VALUES (gen_random_uuid(), $1, $2, $3, 'PENDING', $4, CURRENT_TIMESTAMP)
     RETURNING id`,
    [data.invoiceId, data.userId, data.jumlah, data.buktiTransfer],
  );

  return findPaymentById(result.rows[0].id, client);
}

export async function findPaymentById(id, client = pool) {
  const result = await client.query(
    `${PAYMENT_SELECT}
     WHERE p.id = $1 AND p."deletedAt" IS NULL
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

/** Mengunci baris pembayaran untuk pencegahan verifikasi ganda. */
export async function findPaymentByIdForUpdate(id, client = pool) {
  const result = await client.query(
    `${PAYMENT_SELECT}
     WHERE p.id = $1 AND p."deletedAt" IS NULL
     FOR UPDATE OF p
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

/** Antrian pembayaran yang menunggu verifikasi pengurus. */
export async function findPendingPayments(limit = 50, client = pool) {
  const result = await client.query(
    `${PAYMENT_SELECT}
     WHERE p.status = 'PENDING' AND p."deletedAt" IS NULL
     ORDER BY p."createdAt" ASC
     LIMIT $1`,
    [limit],
  );

  return result.rows;
}

export async function updatePaymentStatus(id, status, client = pool) {
  const result = await client.query(
    `UPDATE public."Payment"
     SET status = $2
     WHERE id = $1 AND "deletedAt" IS NULL
     RETURNING id`,
    [id, status],
  );

  if (result.rowCount === 0) return null;

  return findPaymentById(id, client);
}
