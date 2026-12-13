import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createNotification,
  formatNotification,
  getUnreadCount,
  listNotifications,
  markAllNotificationsRead,
  markNotificationRead,
} from '../../../src/services/notification.service.js';

const OWNER_ID = '11111111-1111-4111-8111-111111111111';
const OTHER_ID = '11111111-1111-4111-8111-111111111191';
const NOTIF_ID = '71111111-1111-4111-8111-111111111101';

function notificationRow(overrides = {}) {
  return {
    id: NOTIF_ID,
    userId: OWNER_ID,
    judul: 'Iuran November menunggu verifikasi',
    pesan: 'Bukti transfer iuran November sudah diterima dan sedang diverifikasi bendahara.',
    isRead: false,
    createdAt: new Date('2026-12-09T08:00:00Z'),
    ...overrides,
  };
}

function createRepository(overrides = {}) {
  const calls = {
    findByUser: null,
    countByUser: 0,
    findForUser: [],
    markRead: [],
    markAll: 0,
    created: null,
  };

  return {
    calls,
    repository: {
      findNotificationsByUser: async (userId, params) => {
        calls.findByUser = { userId, params };
        return [notificationRow({ userId })];
      },
      countNotificationsByUser: async () => {
        calls.countByUser += 1;
        return { total: 2, unread: 1 };
      },
      findNotificationByIdForUser: async (id, userId) => {
        calls.findForUser.push({ id, userId });
        return notificationRow({ id, userId });
      },
      markNotificationRead: async (id, userId) => {
        calls.markRead.push({ id, userId });
        return notificationRow({ id, userId, isRead: true });
      },
      markAllNotificationsRead: async () => {
        calls.markAll += 1;
        return 3;
      },
      createNotification: async (data) => {
        calls.created = data;
        return notificationRow(data);
      },
      ...overrides,
    },
  };
}

test('formatNotification menghasilkan penanda belum dibaca', () => {
  const notification = formatNotification(notificationRow());

  assert.equal(notification.isRead, false);
  assert.equal(notification.judul, 'Iuran November menunggu verifikasi');
  assert.equal(notification.createdAt, '2026-12-09T08:00:00.000Z');
});

test('listNotifications hanya meminta data pemilik dan menyertakan jumlah', async () => {
  const { calls, repository } = createRepository();

  const result = await listNotifications(
    { userId: OWNER_ID, unreadOnly: true, limit: 10, offset: 0 },
    repository,
  );

  assert.equal(calls.findByUser.userId, OWNER_ID);
  assert.equal(calls.findByUser.params.unreadOnly, true);
  assert.equal(result.total, 2);
  assert.equal(result.unreadCount, 1);
  assert.equal(result.notifications[0].userId, OWNER_ID);
});

test('listNotifications menolak tanpa userId', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => listNotifications({}, repository),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});

test('getUnreadCount mengembalikan jumlah dari repository', async () => {
  const { repository } = createRepository();

  const result = await getUnreadCount({ userId: OWNER_ID }, repository);

  assert.equal(result.unreadCount, 1);
});

test('markNotificationRead menandai milik sendiri sebagai dibaca', async () => {
  const { calls, repository } = createRepository();

  const notification = await markNotificationRead(
    { userId: OWNER_ID, notificationId: NOTIF_ID },
    repository,
  );

  assert.equal(notification.isRead, true);
  assert.equal(calls.markRead.length, 1);
  assert.equal(calls.markRead[0].userId, OWNER_ID);
});

test('markNotificationRead idempoten untuk yang sudah dibaca', async () => {
  const { calls, repository } = createRepository({
    findNotificationByIdForUser: async (id, userId) =>
      notificationRow({ id, userId, isRead: true }),
  });

  const notification = await markNotificationRead(
    { userId: OWNER_ID, notificationId: NOTIF_ID },
    repository,
  );

  assert.equal(notification.isRead, true);
  assert.equal(calls.markRead.length, 0);
});

test('markNotificationRead menolak notifikasi milik orang lain (404)', async () => {
  const { calls, repository } = createRepository({
    // Repository berbasis pemilik mengembalikan null untuk milik orang lain.
    findNotificationByIdForUser: async () => null,
  });

  await assert.rejects(
    () => markNotificationRead(
      { userId: OTHER_ID, notificationId: NOTIF_ID },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );

  assert.equal(calls.markRead.length, 0);
});

test('markAllNotificationsRead mengembalikan jumlah yang diperbarui', async () => {
  const { calls, repository } = createRepository();

  const result = await markAllNotificationsRead(
    { userId: OWNER_ID },
    repository,
  );

  assert.equal(result.updatedCount, 3);
  assert.equal(calls.markAll, 1);
});

test('createNotification internal menyimpan untuk penerima tertentu', async () => {
  const { calls, repository } = createRepository();

  const notification = await createNotification(
    { userId: OWNER_ID, judul: 'Judul Uji', pesan: 'Pesan uji notifikasi.' },
    repository,
  );

  assert.equal(calls.created.userId, OWNER_ID);
  assert.equal(notification.judul, 'Judul Uji');
  assert.equal(notification.isRead, false);
});

test('createNotification menolak penerima kosong', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => createNotification({ judul: 'X', pesan: 'Y' }, repository),
    (error) => {
      assert.equal(error.statusCode, 400);
      return true;
    },
  );
});
