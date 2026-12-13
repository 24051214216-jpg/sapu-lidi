import assert from 'node:assert/strict';
import test from 'node:test';

import {
  firstValidationMessage,
  notificationIdSchema,
  notificationListQuerySchema,
} from '../../../src/validators/notification.validator.js';

test('notificationListQuerySchema menerima query kosong', () => {
  const result = notificationListQuerySchema.safeParse({});

  assert.equal(result.success, true);
});

test('notificationListQuerySchema mengubah unreadOnly dan angka menjadi nilai benar', () => {
  const result = notificationListQuerySchema.safeParse({
    unreadOnly: 'true',
    limit: '20',
    offset: '40',
  });

  assert.equal(result.success, true);
  assert.equal(result.data.unreadOnly, true);
  assert.equal(result.data.limit, 20);
  assert.equal(result.data.offset, 40);
});

test('notificationListQuerySchema mengubah unreadOnly false menjadi false', () => {
  const result = notificationListQuerySchema.safeParse({
    unreadOnly: 'false',
  });

  assert.equal(result.success, true);
  assert.equal(result.data.unreadOnly, false);
});

test('notificationListQuerySchema menolak nilai asing dan rentang salah', () => {
  assert.equal(
    notificationListQuerySchema.safeParse({ unreadOnly: 'ya' }).success,
    false,
  );
  assert.equal(
    notificationListQuerySchema.safeParse({ limit: '0' }).success,
    false,
  );
  assert.equal(
    notificationListQuerySchema.safeParse({ limit: '101' }).success,
    false,
  );
  assert.equal(
    notificationListQuerySchema.safeParse({ offset: '-1' }).success,
    false,
  );
});

test('notificationIdSchema memvalidasi UUID', () => {
  assert.equal(
    notificationIdSchema.safeParse('71111111-1111-4111-8111-111111111101')
      .success,
    true,
  );
  assert.equal(notificationIdSchema.safeParse('bukan-uuid').success, false);
});

test('firstValidationMessage memberi pesan cadangan', () => {
  assert.equal(firstValidationMessage(null), 'Data yang dikirim tidak valid.');
});
