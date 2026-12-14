import assert from 'node:assert/strict';
import test from 'node:test';

import {
  computeBadgeKeys,
  createContribution,
  getMyRewards,
  hasConsecutiveVerified,
  listPendingContributions,
  listPublicSummaries,
  verifyContribution,
} from '../../../src/services/reward.service.js';

const OWNER_ID = '11111111-1111-4111-8111-111111111111';
const OTHER_ID = '11111111-1111-4111-8111-111111111191';
const KETUA_ID = '11111111-1111-4111-8111-111111111112';
const KOORDINATOR_ID = '11111111-1111-4111-8111-111111111114';
const ATTENDANCE_ID = '61111111-1111-4111-8111-111111111901';
const CONTRIBUTION_ID = '71111111-1111-4111-8111-111111111901';
const EVENT_1 = '51111111-1111-4111-8111-111111111101';
const EVENT_2 = '51111111-1111-4111-8111-111111111103';
const EVENT_3 = '51111111-1111-4111-8111-111111111104';

function attendanceRow(overrides = {}) {
  return {
    attendanceId: ATTENDANCE_ID,
    userId: OWNER_ID,
    eventId: EVENT_3,
    waktuAbsen: new Date('2026-12-12T08:05:00Z'),
    isMocked: false,
    namaWarga: 'Budi Santoso (Demo)',
    eventJudul: 'Kerja Bakti Hari Ini (Demo)',
    eventLokasi: 'Lapangan RT 05',
    eventMulaiAt: new Date('2026-12-12T07:00:00Z'),
    eventSelesaiAt: new Date('2026-12-12T11:00:00Z'),
    eventRewardsEligible: true,
    eventDeletedAt: null,
    ...overrides,
  };
}

function contributionRow(overrides = {}) {
  return {
    id: CONTRIBUTION_ID,
    attendanceId: ATTENDANCE_ID,
    userId: OWNER_ID,
    eventId: EVENT_3,
    status: 'PENDING',
    pointsAwarded: 0,
    decisionReason: null,
    verifiedBy: null,
    namaVerifikator: null,
    verifiedAt: null,
    createdAt: new Date('2026-12-12T08:06:00Z'),
    updatedAt: new Date('2026-12-12T08:06:00Z'),
    waktuAbsen: new Date('2026-12-12T08:05:00Z'),
    isMocked: false,
    namaWarga: 'Budi Santoso (Demo)',
    blokRumah: 'A',
    noRumah: '1',
    eventJudul: 'Kerja Bakti Hari Ini (Demo)',
    eventLokasi: 'Lapangan RT 05',
    eventMulaiAt: new Date('2026-12-12T07:00:00Z'),
    eventSelesaiAt: new Date('2026-12-12T11:00:00Z'),
    eventRewardsEligible: true,
    eventDeletedAt: null,
    ...overrides,
  };
}

function createDependencies({
  attendance = attendanceRow(),
  contribution = contributionRow(),
  stats = { verifiedCount: 5, pendingCount: 0, rejectedCount: 0, totalPoints: 10 },
  eligibleEventIds = [EVENT_1, EVENT_2, EVENT_3],
  verifiedEventIds = [EVENT_1, EVENT_2, EVENT_3],
  ledgerResult = { id: 'ledger-1' },
} = {}) {
  const calls = {
    created: null,
    updates: [],
    ledger: [],
    badges: [],
  };

  const rewards = {
    async findAttendanceForContribution() {
      return attendance;
    },
    async createContribution(data) {
      calls.created = data;
      return {
        contribution: contributionRow({
          attendanceId: data.attendanceId,
          userId: data.userId,
          eventId: data.eventId,
        }),
        created: true,
      };
    },
    async findContributionByIdForUpdate() {
      return contribution;
    },
    async updateContributionDecision(id, data) {
      calls.updates.push({ id, ...data });
      return contributionRow({
        status: data.status,
        pointsAwarded: data.pointsAwarded,
        decisionReason: data.decisionReason,
        verifiedBy: data.verifiedBy,
        namaVerifikator: 'Ketua RT (Demo)',
        verifiedAt: new Date('2026-12-12T09:00:00Z'),
      });
    },
    async insertLedgerEntry(data) {
      calls.ledger.push(data);
      return ledgerResult;
    },
    async getUserRewardStats() {
      return stats;
    },
    async findEligibleEventIdsOrdered() {
      return eligibleEventIds;
    },
    async findVerifiedEventIdsByUser() {
      return verifiedEventIds;
    },
    async awardBadge(data) {
      calls.badges.push(data);
      return {
        id: `badge-${data.badgeKey}`,
        userId: data.userId,
        badgeKey: data.badgeKey,
        contributionId: data.contributionId,
        awardedAt: new Date('2026-12-12T09:00:00Z'),
      };
    },
    async findBadgesByUser() {
      return [
        {
          id: 'badge-existing',
          userId: OWNER_ID,
          badgeKey: 'RELAWAN_AKTIF',
          contributionId: CONTRIBUTION_ID,
          awardedAt: new Date('2026-12-01T09:00:00Z'),
        },
      ];
    },
    async findContributionsByUser() {
      return [contribution];
    },
    async findLedgerByUser() {
      return [
        {
          id: 'ledger-existing',
          contributionId: CONTRIBUTION_ID,
          userId: OWNER_ID,
          eventId: EVENT_3,
          entryType: 'EARNED',
          points: 2,
          description: 'Kontribusi gotong royong: Kerja Bakti',
          eventJudul: 'Kerja Bakti Hari Ini (Demo)',
          createdAt: new Date('2026-12-12T09:00:00Z'),
        },
      ];
    },
    async findPendingContributions() {
      return [contribution];
    },
    async findPublicRewardSummaries() {
      return [
        {
          userId: OWNER_ID,
          nama: 'Budi Santoso (Demo)',
          totalPoints: 10,
          verifiedCount: 5,
        },
      ];
    },
    async findBadgesByUsers() {
      return [
        {
          id: 'badge-existing',
          userId: OWNER_ID,
          badgeKey: 'RELAWAN_AKTIF',
          contributionId: CONTRIBUTION_ID,
          awardedAt: new Date('2026-12-01T09:00:00Z'),
        },
      ];
    },
  };

  return {
    calls,
    rewards,
    transactionRunner: async (callback) => callback({}),
  };
}

test('streak badge reset ketika satu kegiatan layak terlewat', () => {
  assert.equal(
    hasConsecutiveVerified(
      [EVENT_1, EVENT_2, EVENT_3],
      [EVENT_1, EVENT_3],
      3,
    ),
    false,
  );
  assert.equal(
    hasConsecutiveVerified(
      [EVENT_1, EVENT_2, EVENT_3],
      [EVENT_1, EVENT_2, EVENT_3],
      3,
    ),
    true,
  );
});

test('computeBadgeKeys menerapkan ambang jumlah dan streak', () => {
  assert.deepEqual(
    computeBadgeKeys({
      verifiedCount: 5,
      eligibleEventIds: [EVENT_1, EVENT_2, EVENT_3],
      verifiedEventIds: [EVENT_1, EVENT_2],
    }),
    ['RELAWAN_AKTIF'],
  );
  assert.deepEqual(
    computeBadgeKeys({
      verifiedCount: 20,
      eligibleEventIds: [EVENT_1, EVENT_2, EVENT_3],
      verifiedEventIds: [EVENT_1, EVENT_2, EVENT_3],
    }),
    [
      'RELAWAN_AKTIF',
      'SAHABAT_LINGKUNGAN',
      'PAHLAWAN_GOTONG_ROYONG',
      'WARGA_KONSISTEN',
    ],
  );
});

test('warga dapat mengajukan kontribusi dari absensi layak miliknya', async () => {
  const deps = createDependencies();

  const result = await createContribution(
    { userId: OWNER_ID, role: 'WARGA', attendanceId: ATTENDANCE_ID },
    deps,
  );

  assert.equal(result.created, true);
  assert.equal(result.contribution.status, 'PENDING');
  assert.equal(result.contribution.pointsAwarded, 0);
  assert.deepEqual(deps.calls.created, {
    attendanceId: ATTENDANCE_ID,
    userId: OWNER_ID,
    eventId: EVENT_3,
  });
});

test('pengajuan kontribusi ditolak untuk absensi milik warga lain', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () =>
      createContribution(
        { userId: OTHER_ID, role: 'WARGA', attendanceId: ATTENDANCE_ID },
        deps,
      ),
    (error) => error.statusCode === 403,
  );
});

test('pengajuan kontribusi ditolak untuk event yang tidak layak', async () => {
  const deps = createDependencies({
    attendance: attendanceRow({ eventRewardsEligible: false }),
  });

  await assert.rejects(
    () =>
      createContribution(
        { userId: OWNER_ID, role: 'WARGA', attendanceId: ATTENDANCE_ID },
        deps,
      ),
    (error) => error.statusCode === 409,
  );
});

test('pengajuan kontribusi ditolak untuk selain WARGA', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () =>
      createContribution(
        { userId: KETUA_ID, role: 'KETUA_RT', attendanceId: ATTENDANCE_ID },
        deps,
      ),
    (error) => error.statusCode === 403,
  );
});

test('getMyRewards memetakan ringkasan, riwayat, dan ledger', async () => {
  const deps = createDependencies();

  const result = await getMyRewards(
    { userId: OWNER_ID, role: 'WARGA' },
    deps.rewards,
  );

  assert.equal(result.summary.totalPoints, 10);
  assert.equal(result.summary.verifiedCount, 5);
  assert.equal(result.summary.badges[0].key, 'RELAWAN_AKTIF');
  assert.equal(result.contributions[0].status, 'PENDING');
  assert.equal(result.ledger[0].points, 2);
});

test('ringkasan komunitas hanya untuk Ketua RT dan hanya memuat field publik', async () => {
  const deps = createDependencies();

  const result = await listPublicSummaries(
    { userId: KETUA_ID, role: 'KETUA_RT' },
    deps.rewards,
  );

  assert.equal(result.total, 1);
  assert.equal(result.summaries[0].nama, 'Budi Santoso (Demo)');
  assert.equal(result.summaries[0].totalPoints, 10);
  assert.equal(result.summaries[0].badges[0].label, 'Relawan Aktif');
  assert.equal('noHp' in result.summaries[0], false);

  await assert.rejects(
    () =>
      listPublicSummaries(
        { userId: OTHER_ID, role: 'WARGA' },
        deps.rewards,
      ),
    (error) => error.statusCode === 403,
  );
  await assert.rejects(
    () =>
      listPublicSummaries(
        { userId: KOORDINATOR_ID, role: 'KOORDINATOR' },
        deps.rewards,
      ),
    (error) => error.statusCode === 403,
  );
});

test('antrean pending hanya untuk Ketua RT pada MVP', async () => {
  const deps = createDependencies();

  const result = await listPendingContributions(
    { userId: KETUA_ID, role: 'KETUA_RT' },
    deps.rewards,
  );

  assert.equal(result.total, 1);

  await assert.rejects(
    () =>
      listPendingContributions(
        { userId: KOORDINATOR_ID, role: 'KOORDINATOR' },
        deps.rewards,
      ),
    (error) => error.statusCode === 403,
  );
});

test('Ketua RT memverifikasi kontribusi: ledger 2 poin dan badge dicatat', async () => {
  const deps = createDependencies();

  const result = await verifyContribution(
    {
      userId: KETUA_ID,
      role: 'KETUA_RT',
      contributionId: CONTRIBUTION_ID,
      status: 'VERIFIED',
    },
    deps,
  );

  assert.equal(result.contribution.status, 'VERIFIED');
  assert.equal(result.contribution.pointsAwarded, 2);
  assert.deepEqual(
    deps.calls.updates.map((call) => [call.status, call.pointsAwarded]),
    [['VERIFIED', 2]],
  );
  assert.equal(deps.calls.ledger.length, 1);
  assert.equal(deps.calls.ledger[0].entryType, 'EARNED');
  assert.equal(deps.calls.ledger[0].points, 2);
  assert.deepEqual(
    result.awardedBadges.map((badge) => badge.key),
    ['RELAWAN_AKTIF', 'WARGA_KONSISTEN'],
  );
});

test('Koordinator tidak dapat memverifikasi kontribusi pada MVP', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () =>
      verifyContribution(
        {
          userId: KOORDINATOR_ID,
          role: 'KOORDINATOR',
          contributionId: CONTRIBUTION_ID,
          status: 'VERIFIED',
        },
        deps,
      ),
    (error) => error.statusCode === 403,
  );
  assert.deepEqual(deps.calls.ledger, []);
});

test('penolakan wajib beralasan dan tidak menulis ledger', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () =>
      verifyContribution(
        {
          userId: KETUA_ID,
          role: 'KETUA_RT',
          contributionId: CONTRIBUTION_ID,
          status: 'REJECTED',
        },
        deps,
      ),
    (error) => error.statusCode === 400,
  );

  const result = await verifyContribution(
    {
      userId: KETUA_ID,
      role: 'KETUA_RT',
      contributionId: CONTRIBUTION_ID,
      status: 'REJECTED',
      reason: 'Tidak hadir pada sesi kerja fisik.',
    },
    deps,
  );

  assert.equal(result.contribution.status, 'REJECTED');
  assert.equal(result.contribution.pointsAwarded, 0);
  assert.deepEqual(deps.calls.ledger, []);
  assert.deepEqual(deps.calls.badges, []);
});

test('keputusan ganda ditolak dengan 409', async () => {
  const deps = createDependencies({
    contribution: contributionRow({ status: 'VERIFIED', pointsAwarded: 2 }),
  });

  await assert.rejects(
    () =>
      verifyContribution(
        {
          userId: KETUA_ID,
          role: 'KETUA_RT',
          contributionId: CONTRIBUTION_ID,
          status: 'VERIFIED',
        },
        deps,
      ),
    (error) => error.statusCode === 409,
  );
  assert.deepEqual(deps.calls.ledger, []);
});

test('ledger ganda dibatalkan agar poin tidak tercatat dua kali', async () => {
  const deps = createDependencies({ ledgerResult: null });

  await assert.rejects(
    () =>
      verifyContribution(
        {
          userId: KETUA_ID,
          role: 'KETUA_RT',
          contributionId: CONTRIBUTION_ID,
          status: 'VERIFIED',
        },
        deps,
      ),
    (error) => error.statusCode === 409,
  );
  assert.deepEqual(deps.calls.badges, []);
});
