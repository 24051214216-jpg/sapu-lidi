import assert from 'node:assert/strict';
import test from 'node:test';

import {
  contributionIdSchema,
  createContributionSchema,
  rewardListQuerySchema,
  verifyContributionSchema,
} from '../../../src/validators/reward.validator.js';

const ATTENDANCE_ID = '61111111-1111-4111-8111-111111111901';

test('createContributionSchema menerima attendanceId UUID', () => {
  const result = createContributionSchema.safeParse({
    attendanceId: ATTENDANCE_ID,
  });

  assert.equal(result.success, true);
  assert.equal(result.data.attendanceId, ATTENDANCE_ID);
});

test('createContributionSchema menolak ID yang bukan UUID', () => {
  const result = createContributionSchema.safeParse({
    attendanceId: 'bukan-uuid',
  });

  assert.equal(result.success, false);
});

test('verifyContributionSchema hanya menerima VERIFIED atau REJECTED', () => {
  assert.equal(
    verifyContributionSchema.safeParse({ status: 'VERIFIED' }).success,
    true,
  );
  assert.equal(
    verifyContributionSchema.safeParse({
      status: 'REJECTED',
      reason: ' Bukti kerja fisik tidak cukup. ',
    }).data.reason,
    'Bukti kerja fisik tidak cukup.',
  );
  assert.equal(
    verifyContributionSchema.safeParse({ status: 'PENDING' }).success,
    false,
  );
});

test('contributionIdSchema menolak ID yang bukan UUID', () => {
  assert.equal(contributionIdSchema.safeParse('salah').success, false);
  assert.equal(contributionIdSchema.safeParse(ATTENDANCE_ID).success, true);
});

test('rewardListQuerySchema mengubah limit dan menolak di luar rentang', () => {
  assert.equal(rewardListQuerySchema.safeParse({ limit: '50' }).data.limit, 50);
  assert.equal(rewardListQuerySchema.safeParse({ limit: '101' }).success, false);
  assert.equal(rewardListQuerySchema.safeParse({ limit: '0' }).success, false);
});
