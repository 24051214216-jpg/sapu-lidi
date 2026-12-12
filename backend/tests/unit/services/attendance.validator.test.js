import assert from 'node:assert/strict';
import test from 'node:test';

import {
  attendanceIdSchema,
  attendanceListQuerySchema,
  createAttendanceSchema,
  firstValidationMessage,
} from '../../../src/validators/attendance.validator.js';

const EVENT_ID = '51111111-1111-4111-8111-111111111104';

function validBody(overrides = {}) {
  return {
    eventId: EVENT_ID,
    latitude: '-6.194400',
    longitude: '106.822900',
    isMocked: 'false',
    ...overrides,
  };
}

test('createAttendanceSchema menerima field multipart berupa string', () => {
  const result = createAttendanceSchema.safeParse(validBody());

  assert.equal(result.success, true);
  assert.equal(result.data.latitude, -6.1944);
  assert.equal(result.data.longitude, 106.8229);
  assert.equal(result.data.isMocked, false);
});

test('createAttendanceSchema mengubah isMocked true dan default false', () => {
  const mocked = createAttendanceSchema.safeParse(
    validBody({ isMocked: 'true' }),
  );
  assert.equal(mocked.success, true);
  assert.equal(mocked.data.isMocked, true);

  const withoutFlag = createAttendanceSchema.safeParse(
    validBody({ isMocked: undefined }),
  );
  assert.equal(withoutFlag.success, true);
  assert.equal(withoutFlag.data.isMocked, false);
});

test('createAttendanceSchema menolak flag isMocked asing', () => {
  const result = createAttendanceSchema.safeParse(
    validBody({ isMocked: 'ya' }),
  );

  assert.equal(result.success, false);
});

test('createAttendanceSchema menolak eventId yang bukan UUID', () => {
  const result = createAttendanceSchema.safeParse(
    validBody({ eventId: 'bukan-uuid' }),
  );

  assert.equal(result.success, false);
});

test('createAttendanceSchema menolak koordinat di luar rentang atau bukan angka', () => {
  for (const latitude of ['-91', '91', 'bukan-angka', '']) {
    const result = createAttendanceSchema.safeParse(validBody({ latitude }));
    assert.equal(result.success, false, latitude);
  }

  for (const longitude of ['-181', '181', 'timur']) {
    const result = createAttendanceSchema.safeParse(validBody({ longitude }));
    assert.equal(result.success, false, longitude);
  }
});

test('createAttendanceSchema menerima koordinat tepat pada batas rentang', () => {
  assert.equal(
    createAttendanceSchema.safeParse(
      validBody({ latitude: '90', longitude: '-180' }),
    ).success,
    true,
  );
});

test('attendanceListQuerySchema menerima eventId dan limit', () => {
  const result = attendanceListQuerySchema.safeParse({
    eventId: EVENT_ID,
    limit: '25',
  });

  assert.equal(result.success, true);
  assert.equal(result.data.limit, 25);
});

test('attendanceListQuerySchema menolak eventId bukan UUID', () => {
  assert.equal(
    attendanceListQuerySchema.safeParse({ eventId: 'abc' }).success,
    false,
  );
});

test('attendanceIdSchema memvalidasi UUID absensi', () => {
  assert.equal(
    attendanceIdSchema.safeParse('61111111-1111-4111-8111-111111111901')
      .success,
    true,
  );
  assert.equal(attendanceIdSchema.safeParse('bukan-uuid').success, false);
});

test('firstValidationMessage memberi pesan cadangan', () => {
  assert.equal(firstValidationMessage(null), 'Data yang dikirim tidak valid.');
});
