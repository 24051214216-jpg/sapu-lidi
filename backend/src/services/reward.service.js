import {
  BADGES,
  BADGE_BY_KEY,
  CONTRIBUTION_DECISIONS,
  CONTRIBUTION_STATUS,
  CONTRIBUTION_STATUS_LABEL,
  LEDGER_ENTRY_TYPE,
  REWARD_POINTS_PER_CONTRIBUTION,
} from '../constants/rewards.js';
import {
  canSubmitContribution,
  canVerifyContribution,
  canViewPendingContributions,
  canViewRewardSummaries,
} from '../policies/rewards.policy.js';
import * as rewardRepository from '../repositories/reward.repository.js';
import { AppError } from '../utils/app_error.js';
import { withTransaction } from '../utils/transaction.js';

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);
  return Number.isNaN(date.getTime()) ? null : date.toISOString();
}

export function formatBadge(row) {
  const badge = BADGE_BY_KEY[row.badgeKey];

  return {
    key: row.badgeKey,
    label: badge?.label ?? row.badgeKey,
    description: badge?.description ?? null,
    awardedAt: isoOrNull(row.awardedAt),
  };
}

export function formatContribution(row) {
  return {
    id: row.id,
    attendanceId: row.attendanceId,
    userId: row.userId,
    eventId: row.eventId,
    status: row.status,
    statusLabel: CONTRIBUTION_STATUS_LABEL[row.status] ?? row.status,
    pointsAwarded: Number(row.pointsAwarded ?? 0),
    decisionReason: row.decisionReason ?? null,
    verifiedBy: row.verifiedBy ?? null,
    namaVerifikator: row.namaVerifikator ?? null,
    verifiedAt: isoOrNull(row.verifiedAt),
    createdAt: isoOrNull(row.createdAt),
    updatedAt: isoOrNull(row.updatedAt),
    waktuAbsen: isoOrNull(row.waktuAbsen),
    isMocked: row.isMocked === true,
    namaWarga: row.namaWarga ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    eventJudul: row.eventJudul ?? null,
    eventLokasi: row.eventLokasi ?? null,
    eventMulaiAt: isoOrNull(row.eventMulaiAt),
    eventSelesaiAt: isoOrNull(row.eventSelesaiAt),
    eventRewardsEligible: row.eventRewardsEligible === true,
  };
}

export function formatLedgerEntry(row) {
  return {
    id: row.id,
    contributionId: row.contributionId,
    userId: row.userId,
    eventId: row.eventId,
    entryType: row.entryType,
    points: Number(row.points ?? 0),
    description: row.description,
    eventJudul: row.eventJudul ?? null,
    createdAt: isoOrNull(row.createdAt),
  };
}

/**
 * Menguji apakah terdapat rangkaian kegiatan layak berurutan yang seluruhnya
 * terverifikasi. Urutan adalah urutan jadwal Event layak; satu kegiatan yang
 * terlewat mereset rangkaian.
 */
export function hasConsecutiveVerified(
  orderedEligibleEventIds,
  verifiedEventIds,
  required = 3,
) {
  const verified = new Set(verifiedEventIds ?? []);
  let run = 0;

  for (const eventId of orderedEligibleEventIds ?? []) {
    run = verified.has(eventId) ? run + 1 : 0;

    if (run >= required) return true;
  }

  return false;
}

/** Badge yang seharusnya dimiliki warga berdasarkan status terkininya. */
export function computeBadgeKeys({
  verifiedCount = 0,
  eligibleEventIds = [],
  verifiedEventIds = [],
} = {}) {
  const keys = [];

  for (const badge of BADGES) {
    if (
      badge.requiredVerifiedCount &&
      verifiedCount >= badge.requiredVerifiedCount
    ) {
      keys.push(badge.key);
    }

    if (
      badge.requiredStreak &&
      hasConsecutiveVerified(
        eligibleEventIds,
        verifiedEventIds,
        badge.requiredStreak,
      )
    ) {
      keys.push(badge.key);
    }
  }

  return keys;
}

/**
 * Membuat pengajuan kontribusi dari satu Attendance milik warga.
 * Operasi bersifat idempotent melalui UNIQUE RewardContribution.attendanceId.
 */
export async function createContribution(
  { userId, role, attendanceId },
  dependencies = {},
) {
  const rewards = dependencies.rewards ?? rewardRepository;

  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canSubmitContribution(role)) {
    throw new AppError(
      'Hanya warga yang dapat mengajukan kontribusi Rewards.',
      403,
    );
  }

  const attendance = await rewards.findAttendanceForContribution(attendanceId);

  if (!attendance) {
    throw new AppError('Absensi tidak ditemukan.', 404);
  }

  if (attendance.userId !== userId) {
    throw new AppError('Absensi ini bukan milik kamu.', 403);
  }

  if (attendance.eventDeletedAt || attendance.eventRewardsEligible !== true) {
    throw new AppError(
      'Kegiatan ini tidak memenuhi syarat Rewards.',
      409,
    );
  }

  const result = await rewards.createContribution({
    attendanceId: attendance.attendanceId ?? attendanceId,
    userId,
    eventId: attendance.eventId,
  });

  if (!result?.contribution) {
    throw new AppError('Pengajuan kontribusi gagal disimpan.', 500);
  }

  return {
    contribution: formatContribution(result.contribution),
    created: result.created === true,
  };
}

/** Ringkasan, riwayat kontribusi, dan ledger milik pengguna yang login. */
export async function getMyRewards({ userId }, repository = rewardRepository) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const [stats, badgeRows, contributionRows, ledgerRows] = await Promise.all([
    repository.getUserRewardStats(userId),
    repository.findBadgesByUser(userId),
    repository.findContributionsByUser(userId),
    repository.findLedgerByUser(userId),
  ]);

  return {
    summary: {
      totalPoints: Number(stats?.totalPoints ?? 0),
      verifiedCount: Number(stats?.verifiedCount ?? 0),
      pendingCount: Number(stats?.pendingCount ?? 0),
      rejectedCount: Number(stats?.rejectedCount ?? 0),
      badges: badgeRows.map(formatBadge),
    },
    contributions: contributionRows.map(formatContribution),
    ledger: ledgerRows.map(formatLedgerEntry),
  };
}

/** Ringkasan komunitas lintaswarga khusus Ketua RT. */
export async function listPublicSummaries(
  { userId, role, limit = 100 },
  repository = rewardRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canViewRewardSummaries(role)) {
    throw new AppError(
      'Hanya Ketua RT yang dapat melihat ringkasan komunitas Rewards.',
      403,
    );
  }

  const rows = await repository.findPublicRewardSummaries(limit);
  const badgeRows = await repository.findBadgesByUsers(
    rows.map((row) => row.userId),
  );
  const badgesByUser = new Map();

  for (const row of badgeRows) {
    const existing = badgesByUser.get(row.userId) ?? [];
    existing.push(formatBadge(row));
    badgesByUser.set(row.userId, existing);
  }

  const summaries = rows.map((row) => ({
    userId: row.userId,
    nama: row.nama,
    totalPoints: Number(row.totalPoints ?? 0),
    verifiedCount: Number(row.verifiedCount ?? 0),
    badges: badgesByUser.get(row.userId) ?? [],
  }));

  return { summaries, total: summaries.length };
}

/** Antrean kontribusi PENDING khusus verifikator yang berwenang. */
export async function listPendingContributions(
  { userId, role },
  repository = rewardRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canViewPendingContributions(role)) {
    throw new AppError(
      'Hanya Ketua RT yang dapat melihat antrean verifikasi Rewards.',
      403,
    );
  }

  const rows = await repository.findPendingContributions(50);

  return {
    contributions: rows.map(formatContribution),
    total: rows.length,
  };
}

/**
 * Keputusan verifikator atas satu kontribusi.
 *
 * VERIFIED dicatat dalam satu transaksi bersama ledger poin dan pemberian
 * badge. REJECTED bersifat final untuk Attendance tersebut; koreksi tidak
 * termasuk MVP karena dampaknya terhadap badge/streak belum ditetapkan.
 */
export async function verifyContribution(
  { userId, role, contributionId, status, reason },
  dependencies = {},
) {
  const rewards = dependencies.rewards ?? rewardRepository;
  const runTransaction = dependencies.transactionRunner ?? withTransaction;
  const decisionReason =
    typeof reason === 'string' && reason.trim() ? reason.trim() : null;

  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canVerifyContribution(role)) {
    throw new AppError(
      'Hanya Ketua RT yang dapat memverifikasi kontribusi Rewards.',
      403,
    );
  }

  if (!CONTRIBUTION_DECISIONS.includes(status)) {
    throw new AppError('Status keputusan verifikasi tidak valid.', 400);
  }

  if (status === CONTRIBUTION_STATUS.REJECTED && !decisionReason) {
    throw new AppError('Alasan penolakan wajib diisi.', 400);
  }

  return runTransaction(async (client) => {
    const contribution = await rewards.findContributionByIdForUpdate(
      contributionId,
      client,
    );

    if (!contribution) {
      throw new AppError('Pengajuan kontribusi tidak ditemukan.', 404);
    }

    if (contribution.status !== CONTRIBUTION_STATUS.PENDING) {
      throw new AppError(
        `Pengajuan ini sudah berstatus ${
          CONTRIBUTION_STATUS_LABEL[contribution.status] ?? contribution.status
        }.`,
        409,
      );
    }

    if (
      contribution.eventDeletedAt ||
      contribution.eventRewardsEligible !== true
    ) {
      throw new AppError(
        'Kegiatan ini tidak lagi memenuhi syarat Rewards.',
        409,
      );
    }

    if (status === CONTRIBUTION_STATUS.REJECTED) {
      const updated = await rewards.updateContributionDecision(
        contribution.id,
        {
          status,
          pointsAwarded: 0,
          verifiedBy: userId,
          decisionReason,
        },
        client,
      );

      if (!updated) {
        throw new AppError('Pengajuan kontribusi gagal diperbarui.', 500);
      }

      return {
        contribution: formatContribution(updated),
        awardedBadges: [],
      };
    }

    const updated = await rewards.updateContributionDecision(
      contribution.id,
      {
        status,
        pointsAwarded: REWARD_POINTS_PER_CONTRIBUTION,
        verifiedBy: userId,
        decisionReason,
      },
      client,
    );

    if (!updated) {
      throw new AppError('Pengajuan kontribusi gagal diperbarui.', 500);
    }

    const ledger = await rewards.insertLedgerEntry(
      {
        contributionId: contribution.id,
        userId: contribution.userId,
        eventId: contribution.eventId,
        entryType: LEDGER_ENTRY_TYPE.EARNED,
        points: REWARD_POINTS_PER_CONTRIBUTION,
        description: `Kontribusi gotong royong: ${contribution.eventJudul ?? 'Kegiatan warga'}`,
      },
      client,
    );

    if (!ledger) {
      throw new AppError('Poin kontribusi ini sudah pernah dicatat.', 409);
    }

    const stats = await rewards.getUserRewardStats(contribution.userId, client);
    const [eligibleEventIds, verifiedEventIds] = await Promise.all([
      rewards.findEligibleEventIdsOrdered(client),
      rewards.findVerifiedEventIdsByUser(contribution.userId, client),
    ]);
    const badgeKeys = computeBadgeKeys({
      verifiedCount: Number(stats?.verifiedCount ?? 0),
      eligibleEventIds,
      verifiedEventIds,
    });
    const awardedBadges = [];

    for (const badgeKey of badgeKeys) {
      const badge = await rewards.awardBadge(
        {
          userId: contribution.userId,
          badgeKey,
          contributionId: contribution.id,
        },
        client,
      );

      if (badge) {
        awardedBadges.push(formatBadge(badge));
      }
    }

    return {
      contribution: formatContribution(updated),
      awardedBadges,
    };
  });
}
