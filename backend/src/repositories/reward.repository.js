import { pool } from '../config/database.js';

const CONTRIBUTION_SELECT = `
  SELECT
    c.id,
    c."attendanceId",
    c."userId",
    c."eventId",
    c.status,
    c."pointsAwarded",
    c."decisionReason",
    c."verifiedBy",
    c."verifiedAt",
    c."createdAt",
    c."updatedAt",
    a."waktuAbsen",
    a."isMocked",
    u.nama AS "namaWarga",
    u."blokRumah",
    u."noRumah",
    v.nama AS "namaVerifikator",
    e.judul AS "eventJudul",
    e.lokasi AS "eventLokasi",
    e."mulaiAt" AS "eventMulaiAt",
    e."selesaiAt" AS "eventSelesaiAt",
    e."rewardsEligible" AS "eventRewardsEligible",
    e."deletedAt" AS "eventDeletedAt"
  FROM public."RewardContribution" c
  JOIN public."Attendance" a ON a.id = c."attendanceId"
  JOIN public."User" u ON u.id = c."userId"
  LEFT JOIN public."User" v ON v.id = c."verifiedBy"
  JOIN public."Event" e ON e.id = c."eventId"
`;

const LEDGER_SELECT = `
  SELECT
    l.id,
    l."contributionId",
    l."userId",
    l."eventId",
    l."entryType",
    l.points,
    l.description,
    l."createdAt",
    e.judul AS "eventJudul"
  FROM public."RewardPointLedger" l
  JOIN public."Event" e ON e.id = l."eventId"
`;

/** Attendance beserta Event untuk membuat pengajuan kontribusi. */
export async function findAttendanceForContribution(attendanceId, client = pool) {
  const result = await client.query(
    `SELECT
       a.id AS "attendanceId",
       a."userId",
       a."eventId",
       a."waktuAbsen",
       a."isMocked",
       u.nama AS "namaWarga",
       e.judul AS "eventJudul",
       e.lokasi AS "eventLokasi",
       e."mulaiAt" AS "eventMulaiAt",
       e."selesaiAt" AS "eventSelesaiAt",
       e."rewardsEligible" AS "eventRewardsEligible",
       e."deletedAt" AS "eventDeletedAt"
     FROM public."Attendance" a
     JOIN public."User" u ON u.id = a."userId"
     JOIN public."Event" e ON e.id = a."eventId"
     WHERE a.id = $1
     LIMIT 1`,
    [attendanceId],
  );

  return result.rows[0] || null;
}

export async function findContributionByAttendanceId(attendanceId, client = pool) {
  const result = await client.query(
    `${CONTRIBUTION_SELECT}
      WHERE c."attendanceId" = $1
      LIMIT 1`,
    [attendanceId],
  );

  return result.rows[0] || null;
}

export async function findContributionById(id, client = pool) {
  const result = await client.query(
    `${CONTRIBUTION_SELECT}
      WHERE c.id = $1
      LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

/** Mengunci baris kontribusi untuk mencegah keputusan ganda. */
export async function findContributionByIdForUpdate(id, client = pool) {
  const result = await client.query(
    `${CONTRIBUTION_SELECT}
      WHERE c.id = $1
      FOR UPDATE OF c
      LIMIT 1`,
    [id],
  );

  return result.rows[0] || null;
}

/**
 * Membuat pengajuan kontribusi secara idempotent. Satu Attendance hanya
 * dapat menghasilkan satu baris karena UNIQUE(attendanceId).
 */
export async function createContribution(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."RewardContribution" (
       id, "attendanceId", "userId", "eventId", status, "pointsAwarded",
       "createdAt", "updatedAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, 'PENDING', 0, CURRENT_TIMESTAMP,
       CURRENT_TIMESTAMP
     )
     ON CONFLICT ("attendanceId") DO NOTHING
     RETURNING id`,
    [data.attendanceId, data.userId, data.eventId],
  );

  if (result.rows[0]?.id) {
    return {
      contribution: await findContributionById(result.rows[0].id, client),
      created: true,
    };
  }

  return {
    contribution: await findContributionByAttendanceId(data.attendanceId, client),
    created: false,
  };
}

export async function findContributionsByUser(userId, limit = 100, client = pool) {
  const result = await client.query(
    `${CONTRIBUTION_SELECT}
      WHERE c."userId" = $1
      ORDER BY c."createdAt" DESC
      LIMIT $2`,
    [userId, limit],
  );

  return result.rows;
}

export async function findPendingContributions(limit = 50, client = pool) {
  const result = await client.query(
    `${CONTRIBUTION_SELECT}
      WHERE c.status = 'PENDING'
      ORDER BY c."createdAt" ASC
      LIMIT $1`,
    [limit],
  );

  return result.rows;
}

export async function updateContributionDecision(
  id,
  { status, pointsAwarded, verifiedBy, decisionReason },
  client = pool,
) {
  const result = await client.query(
    `UPDATE public."RewardContribution"
        SET status = $2,
            "pointsAwarded" = $3,
            "verifiedBy" = $4,
            "verifiedAt" = CURRENT_TIMESTAMP,
            "decisionReason" = $5,
            "updatedAt" = CURRENT_TIMESTAMP
      WHERE id = $1
      RETURNING id`,
    [id, status, pointsAwarded, verifiedBy, decisionReason ?? null],
  );

  if (result.rowCount === 0) return null;

  return findContributionById(id, client);
}

/** Menambah entri ledger; konflik unik berarti poin sudah pernah dicatat. */
export async function insertLedgerEntry(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."RewardPointLedger" (
       id, "contributionId", "userId", "eventId", "entryType", points,
       description, "createdAt"
     )
     VALUES (
       gen_random_uuid(), $1, $2, $3, $4, $5, $6, CURRENT_TIMESTAMP
     )
     ON CONFLICT ("contributionId", "entryType") DO NOTHING
     RETURNING id`,
    [
      data.contributionId,
      data.userId,
      data.eventId,
      data.entryType,
      data.points,
      data.description,
    ],
  );

  return result.rows[0] || null;
}

export async function findLedgerByUser(userId, limit = 100, client = pool) {
  const result = await client.query(
    `${LEDGER_SELECT}
      WHERE l."userId" = $1
      ORDER BY l."createdAt" DESC
      LIMIT $2`,
    [userId, limit],
  );

  return result.rows;
}

/** Statistik pemilik: total poin selalu berasal dari ledger append-only. */
export async function getUserRewardStats(userId, client = pool) {
  const result = await client.query(
    `SELECT
       COUNT(*) FILTER (WHERE c.status = 'VERIFIED')::int AS "verifiedCount",
       COUNT(*) FILTER (WHERE c.status = 'PENDING')::int AS "pendingCount",
       COUNT(*) FILTER (WHERE c.status = 'REJECTED')::int AS "rejectedCount",
       COALESCE((
         SELECT SUM(l.points)::int
         FROM public."RewardPointLedger" l
         WHERE l."userId" = $1 AND l."entryType" = 'EARNED'
       ), 0) AS "totalPoints"
     FROM public."RewardContribution" c
     WHERE c."userId" = $1`,
    [userId],
  );

  return (
    result.rows[0] ?? {
      verifiedCount: 0,
      pendingCount: 0,
      rejectedCount: 0,
      totalPoints: 0,
    }
  );
}

export async function findBadgesByUser(userId, client = pool) {
  const result = await client.query(
    `SELECT id, "userId", "badgeKey", "contributionId", "awardedAt"
       FROM public."UserBadge"
      WHERE "userId" = $1
      ORDER BY "awardedAt" ASC`,
    [userId],
  );

  return result.rows;
}

export async function findBadgesByUsers(userIds, client = pool) {
  if (!Array.isArray(userIds) || userIds.length === 0) return [];

  const result = await client.query(
    `SELECT id, "userId", "badgeKey", "contributionId", "awardedAt"
       FROM public."UserBadge"
      WHERE "userId" = ANY($1::uuid[])
      ORDER BY "awardedAt" ASC`,
    [userIds],
  );

  return result.rows;
}

/** Memberikan badge satu kali per warga; konflik unik diabaikan. */
export async function awardBadge({ userId, badgeKey, contributionId }, client = pool) {
  const result = await client.query(
    `INSERT INTO public."UserBadge" (
       id, "userId", "badgeKey", "contributionId", "awardedAt"
     )
     VALUES (gen_random_uuid(), $1, $2, $3, CURRENT_TIMESTAMP)
     ON CONFLICT ("userId", "badgeKey") DO NOTHING
     RETURNING id, "userId", "badgeKey", "contributionId", "awardedAt"`,
    [userId, badgeKey, contributionId ?? null],
  );

  return result.rows[0] || null;
}

export async function findEligibleEventIdsOrdered(client = pool) {
  const result = await client.query(
    `SELECT id
       FROM public."Event"
      WHERE "rewardsEligible" = true AND "deletedAt" IS NULL
      ORDER BY "mulaiAt" ASC, id ASC`,
  );

  return result.rows.map((row) => row.id);
}

export async function findVerifiedEventIdsByUser(userId, client = pool) {
  const result = await client.query(
    `SELECT DISTINCT "eventId"
       FROM public."RewardContribution"
      WHERE "userId" = $1 AND status = 'VERIFIED'`,
    [userId],
  );

  return result.rows.map((row) => row.eventId);
}

/**
 * Ringkasan publik sesuai aturan visibilitas: hanya nama, total poin, dan
 * jumlah kegiatan terverifikasi. Badge ditambahkan service dari query kedua.
 */
export async function findPublicRewardSummaries(limit = 100, client = pool) {
  const result = await client.query(
    `SELECT
       u.id AS "userId",
       u.nama,
       COALESCE((
         SELECT SUM(l.points)::int
         FROM public."RewardPointLedger" l
         WHERE l."userId" = u.id AND l."entryType" = 'EARNED'
       ), 0) AS "totalPoints",
       COALESCE((
         SELECT COUNT(*)::int
         FROM public."RewardContribution" c
         WHERE c."userId" = u.id AND c.status = 'VERIFIED'
       ), 0) AS "verifiedCount"
     FROM public."User" u
     WHERE u."deletedAt" IS NULL AND u.status::text = 'AKTIF'
     ORDER BY u.nama ASC
     LIMIT $1`,
    [limit],
  );

  return result.rows;
}
