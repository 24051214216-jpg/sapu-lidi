import { pool } from '../config/database.js';

const ATTENDANCE_COLUMNS = `
  a.id,
  a."userId",
  a."eventId",
  a."fotoSelfie",
  a."isMocked",
  a.latitude,
  a.longitude,
  a."waktuAbsen",
  u.nama AS "namaPeserta",
  u."noHp" AS "noHpPeserta",
  u."blokRumah",
  u."noRumah",
  e.judul AS "eventJudul",
  e.lokasi AS "eventLokasi",
  e."rewardsEligible" AS "eventRewardsEligible"
`;

const ATTENDANCE_FROM = `
  FROM public."Attendance" a
  JOIN public."User" u ON u.id = a."userId"
  JOIN public."Event" e ON e.id = a."eventId"
`;

/** Riwayat absensi milik satu warga. */
export async function findAttendancesByUser(
  userId,
  { eventId = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${ATTENDANCE_COLUMNS}
     ${ATTENDANCE_FROM}
     WHERE a."userId" = $1
       AND ($2::uuid IS NULL OR a."eventId" = $2::uuid)
     ORDER BY a."waktuAbsen" DESC
     LIMIT $3`,
    [userId, eventId, limit],
  );

  return result.rows;
}

/** Seluruh absensi untuk peran yang dapat melihat semua. */
export async function findAllAttendances(
  { eventId = null, limit = 50 } = {},
  client = pool,
) {
  const result = await client.query(
    `SELECT ${ATTENDANCE_COLUMNS}
     ${ATTENDANCE_FROM}
     WHERE ($1::uuid IS NULL OR a."eventId" = $1::uuid)
     ORDER BY a."waktuAbsen" DESC
     LIMIT $2`,
    [eventId, limit],
  );

  return result.rows;
}

export async function findAttendanceById(id, client = pool) {
  const result = await client.query(
    `SELECT ${ATTENDANCE_COLUMNS}
     ${ATTENDANCE_FROM}
     WHERE a.id = $1
     LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

export async function createAttendance(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."Attendance" (
       id, "userId", "eventId", "fotoSelfie", "isMocked",
       latitude, longitude, "waktuAbsen"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, $4, $5, $6, CURRENT_TIMESTAMP
     )
     RETURNING id`,
    [
      data.userId,
      data.eventId,
      data.fotoSelfie,
      data.isMocked,
      data.latitude,
      data.longitude,
    ],
  );

  return findAttendanceById(result.rows[0].id, client);
}
