import assert from 'node:assert/strict';
import test from 'node:test';

import {
  eventIdSchema,
  eventListQuerySchema,
  firstValidationMessage,
} from '../../../src/validators/agenda.validator.js';

test('eventListQuerySchema menerima query kosong', () => {
  const result = eventListQuerySchema.safeParse({});

  assert.equal(result.success, true);
});

test('eventListQuerySchema menerima status turunan dan attendanceOpen', () => {
  for (const status of ['AKAN_DATANG', 'BERLANGSUNG', 'SELESAI']) {
    const result = eventListQuerySchema.safeParse({
      status,
      attendanceOpen: 'true',
      limit: '20',
    });

    assert.equal(result.success, true, status);
    assert.equal(result.data.attendanceOpen, true, status);
    assert.equal(result.data.limit, 20, status);
  }
});

test('eventListQuerySchema mengubah attendanceOpen false menjadi boolean false', () => {
  const result = eventListQuerySchema.safeParse({ attendanceOpen: 'false' });

  assert.equal(result.success, true);
  assert.equal(result.data.attendanceOpen, false);
});

test('eventListQuerySchema menolak status asing', () => {
  const result = eventListQuerySchema.safeParse({ status: 'PENDING' });

  assert.equal(result.success, false);
});

test('eventListQuerySchema menolak attendanceOpen yang bukan true/false', () => {
  const result = eventListQuerySchema.safeParse({ attendanceOpen: 'ya' });

  assert.equal(result.success, false);
});

test('eventListQuerySchema menolak limit di luar rentang', () => {
  assert.equal(eventListQuerySchema.safeParse({ limit: '0' }).success, false);
  assert.equal(eventListQuerySchema.safeParse({ limit: '101' }).success, false);
});

test('eventIdSchema menolak ID yang bukan UUID', () => {
  assert.equal(eventIdSchema.safeParse('bukan-uuid').success, false);
  assert.equal(
    eventIdSchema.safeParse('51111111-1111-4111-8111-111111111103').success,
    true,
  );
});

test('firstValidationMessage memberi pesan cadangan', () => {
  assert.equal(firstValidationMessage(null), 'Data yang dikirim tidak valid.');
});
