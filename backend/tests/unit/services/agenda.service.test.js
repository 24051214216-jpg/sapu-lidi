import assert from 'node:assert/strict';
import test from 'node:test';

import {
  deriveEventStatus,
  formatEvent,
  getEvent,
  listEvents,
} from '../../../src/services/agenda.service.js';

const EVENT_ID = '51111111-1111-4111-8111-111111111103';
const NOW = new Date('2026-12-12T08:00:00Z');

function eventRow(overrides = {}) {
  return {
    id: EVENT_ID,
    judul: 'Kerja Bakti Bulanan',
    deskripsi: 'Kerja bakti rutin membersihkan saluran air dan area taman.',
    lokasi: 'Lapangan RT 05',
    mulaiAt: new Date('2026-12-12T07:00:00Z'),
    selesaiAt: new Date('2026-12-12T10:00:00Z'),
    latitude: -6.1944,
    longitude: 106.8229,
    createdAt: new Date('2026-12-01T08:00:00Z'),
    updatedAt: new Date('2026-12-01T08:00:00Z'),
    ...overrides,
  };
}

function createRepository(overrides = {}) {
  const calls = {
    findEvents: null,
    findEventById: 0,
  };

  return {
    calls,
    repository: {
      findEvents: async (params) => {
        calls.findEvents = params;
        return [eventRow()];
      },
      findEventById: async () => {
        calls.findEventById += 1;
        return eventRow();
      },
      ...overrides,
    },
  };
}

test('deriveEventStatus menurunkan status dari jadwal', () => {
  assert.equal(deriveEventStatus(eventRow(), NOW), 'BERLANGSUNG');

  assert.equal(
    deriveEventStatus(
      eventRow({ mulaiAt: new Date('2026-12-20T07:00:00Z') }),
      NOW,
    ),
    'AKAN_DATANG',
  );

  assert.equal(
    deriveEventStatus(
      eventRow({ selesaiAt: new Date('2026-12-10T10:00:00Z') }),
      NOW,
    ),
    'SELESAI',
  );
});

test('deriveEventStatus pada batas waktu mulai dan selesai adalah berlangsung', () => {
  assert.equal(
    deriveEventStatus(eventRow(), new Date('2026-12-12T07:00:00Z')),
    'BERLANGSUNG',
  );
  assert.equal(
    deriveEventStatus(eventRow(), new Date('2026-12-12T10:00:00Z')),
    'BERLANGSUNG',
  );
});

test('formatEvent menghasilkan label, koordinat, dan penanda absensi', () => {
  const event = formatEvent(eventRow(), NOW);

  assert.equal(event.status, 'BERLANGSUNG');
  assert.equal(event.statusLabel, 'Berlangsung');
  assert.equal(event.hasLocation, true);
  assert.equal(event.isAttendanceOpen, true);
  assert.equal(event.mulaiAt, '2026-12-12T07:00:00.000Z');
  assert.equal(event.latitude, -6.1944);
});

test('formatEvent menandai kegiatan tanpa koordinat tidak dapat dibuka absensinya', () => {
  const event = formatEvent(eventRow({ latitude: null, longitude: null }), NOW);

  assert.equal(event.hasLocation, false);
  assert.equal(event.isAttendanceOpen, false);
  assert.equal(event.latitude, null);
  assert.equal(event.longitude, null);
});

test('formatEvent kegiatan mendatang tidak membuka absensi', () => {
  const event = formatEvent(
    eventRow({ mulaiAt: new Date('2026-12-20T07:00:00Z') }),
    NOW,
  );

  assert.equal(event.status, 'AKAN_DATANG');
  assert.equal(event.isAttendanceOpen, false);
});

test('listEvents meneruskan filter status dan attendanceOpen ke repository', async () => {
  const { calls, repository } = createRepository();

  const result = await listEvents(
    {
      userId: 'warga-1',
      role: 'WARGA',
      status: 'BERLANGSUNG',
      attendanceOpen: true,
      limit: 10,
      now: NOW,
    },
    repository,
  );

  assert.equal(calls.findEvents.status, 'BERLANGSUNG');
  assert.equal(calls.findEvents.attendanceOpen, true);
  assert.equal(calls.findEvents.limit, 10);
  assert.equal(result.total, 1);
  assert.equal(result.events[0].isAttendanceOpen, true);
});

test('listEvents dapat dibaca semua peran terdaftar', async () => {
  for (const role of ['WARGA', 'KOORDINATOR', 'BENDAHARA', 'KETUA_RT', 'PETUGAS_KEAMANAN']) {
    const { repository } = createRepository();

    const result = await listEvents({ userId: 'u-1', role, now: NOW }, repository);

    assert.equal(result.total, 1, role);
  }
});

test('listEvents menolak permintaan tanpa userId', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => listEvents({ role: 'WARGA', now: NOW }, repository),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});

test('listEvents menolak peran tidak dikenal', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => listEvents({ userId: 'u-1', role: 'SUPERADMIN', now: NOW }, repository),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
});

test('getEvent mengembalikan detail kegiatan', async () => {
  const { repository } = createRepository();

  const event = await getEvent(
    { userId: 'warga-1', role: 'WARGA', eventId: EVENT_ID, now: NOW },
    repository,
  );

  assert.equal(event.id, EVENT_ID);
  assert.equal(event.judul, 'Kerja Bakti Bulanan');
});

test('getEvent menolak kegiatan yang tidak ditemukan', async () => {
  const { repository } = createRepository({
    findEventById: async () => null,
  });

  await assert.rejects(
    () => getEvent(
      { userId: 'warga-1', role: 'WARGA', eventId: EVENT_ID, now: NOW },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});

test('getEvent menolak permintaan tanpa userId', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => getEvent({ role: 'WARGA', eventId: EVENT_ID, now: NOW }, repository),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});
