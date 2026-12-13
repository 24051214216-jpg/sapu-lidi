import { pool } from '../config/database.js';

const EVENT_COLUMNS = `
  e.id,
  e.judul,
  e.deskripsi,
  e.lokasi,
  e."mulaiAt",
  e."selesaiAt",
  e.latitude,
  e.longitude,
  e."rewardsEligible",
  e."createdAt",
  e."updatedAt"
`;

// Status kegiatan diturunkan dari waktu; tidak ada kolom status.
const DERIVED_STATUS = `
  CASE
    WHEN $4 < e."mulaiAt" THEN 'AKAN_DATANG'
    WHEN $4 <= e."selesaiAt" THEN 'BERLANGSUNG'
    ELSE 'SELESAI'
  END
`;

/**
 * Daftar kegiatan aktif (tidak soft-deleted).
 * Kegiatan yang akan datang/berlangsung tampil lebih dulu.
 */
export async function findEvents(
  { status = null, attendanceOpen = false, limit = 50, now = new Date() } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${EVENT_COLUMNS}
     FROM public."Event" e
     WHERE e."deletedAt" IS NULL
       AND ($1::text IS NULL OR ${DERIVED_STATUS} = $1)
       AND ($2 = false OR (
         e."mulaiAt" <= $4
         AND $4 <= e."selesaiAt"
         AND e.latitude IS NOT NULL
         AND e.longitude IS NOT NULL
       ))
     ORDER BY
       CASE WHEN e."selesaiAt" < $4 THEN 1 ELSE 0 END,
       e."mulaiAt" ASC
     LIMIT $3`,
    [status, attendanceOpen, limit, now],
  );

  return result.rows;
}

export async function findEventById(id, client = pool) {
  const result = await client.query(
    `SELECT ${EVENT_COLUMNS}
     FROM public."Event" e
     WHERE e.id = $1
       AND e."deletedAt" IS NULL
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}
