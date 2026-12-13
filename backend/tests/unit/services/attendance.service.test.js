import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createAttendance,
  formatAttendance,
  getAttendancePhoto,
  listAttendances,
} from '../../../src/services/attendance.service.js';
import { haversineMeters } from '../../../src/utils/geo_helper.js';
import { detectPhotoType } from '../../../src/middlewares/upload_file.middleware.js';

const OWNER_ID = '11111111-1111-4111-8111-111111111111';
const OTHER_ID = '11111111-1111-4111-8111-111111111191';
const EVENT_ID = '51111111-1111-4111-8111-111111111104';
const ATTENDANCE_ID = '61111111-1111-4111-8111-111111111901';
const NOW = new Date('2026-12-12T08:00:00Z');
const FILENAME = 'selfie-uji.jpg';

function eventRow(overrides = {}) {
  return {
    id: EVENT_ID,
    judul: 'Kerja Bakti Hari Ini (Demo)',
    mulaiAt: new Date('2026-12-12T07:00:00Z'),
    selesaiAt: new Date('2026-12-12T11:00:00Z'),
    latitude: -6.1944,
    longitude: 106.8229,
    ...overrides,
  };
}

function attendanceRow(overrides = {}) {
  return {
    id: ATTENDANCE_ID,
    userId: OWNER_ID,
    eventId: EVENT_ID,
    fotoSelfie: FILENAME,
    isMocked: false,
    latitude: -6.1944,
    longitude: 106.8229,
    waktuAbsen: new Date('2026-12-12T08:05:00Z'),
    namaPeserta: 'Budi Santoso (Demo)',
    noHpPeserta: '081200000001',
    blokRumah: 'A',
    noRumah: '1',
    eventJudul: 'Kerja Bakti Hari Ini (Demo)',
    eventLokasi: 'Lapangan RT 05',
    ...overrides,
  };
}

function createDependencies(overrides = {}) {
  const calls = {
    removed: [],
    created: null,
    rewardCreations: [],
    findAttendancesByUser: 0,
    findAllAttendances: 0,
  };

  const dependencies = {
    attendanceRepository: {
      createAttendance: async (data) => {
        calls.created = data;
        return attendanceRow(data);
      },
      findAttendancesByUser: async () => {
        calls.findAttendancesByUser += 1;
        return [attendanceRow()];
      },
      findAllAttendances: async () => {
        calls.findAllAttendances += 1;
        return [attendanceRow()];
      },
      findAttendanceById: async () => attendanceRow(),
    },
    eventRepository: {
      findEventById: async () => eventRow(),
    },
    rewards: {
      createContribution: async (data) => {
        calls.rewardCreations.push(data);
        return { contribution: { id: 'reward-1' }, created: true };
      },
    },
    storage: {
      remove: async (filename) => {
        calls.removed.push(filename);
      },
    },
    distanceFn: () => 42,
    ...overrides,
  };

  return { calls, dependencies };
}

function validInput(overrides = {}) {
  return {
    eventId: EVENT_ID,
    latitude: -6.1944,
    longitude: 106.8229,
    isMocked: false,
    ...overrides,
  };
}

test('haversineMeters menghasilkan 0 untuk titik yang sama', () => {
  assert.equal(haversineMeters(-6.1944, 106.8229, -6.1944, 106.8229), 0);
});

test('haversineMeters satu derajat latitude sekitar 111 km', () => {
  const distance = haversineMeters(0, 100, 1, 100);

  assert.ok(distance > 111000 && distance < 111400, String(distance));
});

test('haversineMeters simetris', () => {
  const forward = haversineMeters(-6.2, 106.8, -6.19, 106.83);
  const backward = haversineMeters(-6.19, 106.83, -6.2, 106.8);

  assert.ok(Math.abs(forward - backward) < 0.001);
});

test('detectPhotoType mengenali JPEG dan WebP serta menolak teks', () => {
  const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0, 0, 0, 0, 0, 0, 0, 0]);
  const webp = Buffer.concat([
    Buffer.from('RIFF', 'ascii'),
    Buffer.alloc(4),
    Buffer.from('WEBP', 'ascii'),
  ]);
  const text = Buffer.from('ini bukan foto sama sekali', 'utf8');

  assert.equal(detectPhotoType(jpeg), 'image/jpeg');
  assert.equal(detectPhotoType(webp), 'image/webp');
  assert.equal(detectPhotoType(text), null);
  assert.equal(detectPhotoType(Buffer.alloc(3)), null);
});

test('formatAttendance menyertakan isMocked dan waktu server', () => {
  const attendance = formatAttendance(attendanceRow({ isMocked: true }));

  assert.equal(attendance.isMocked, true);
  assert.equal(attendance.waktuAbsen, '2026-12-12T08:05:00.000Z');
  assert.equal(attendance.eventJudul, 'Kerja Bakti Hari Ini (Demo)');
  assert.equal(attendance.fotoSelfie, FILENAME);
});

test('createAttendance berhasil di dalam radius dan tidak menghapus foto', async () => {
  const { calls, dependencies } = createDependencies();

  const attendance = await createAttendance(
    {
      userId: OWNER_ID,
      role: 'WARGA',
      input: validInput({ isMocked: true }),
      photo: { filename: FILENAME },
      now: NOW,
    },
    dependencies,
  );

  assert.equal(calls.created.userId, OWNER_ID);
  assert.equal(calls.created.eventId, EVENT_ID);
  assert.equal(calls.created.fotoSelfie, FILENAME);
  assert.equal(calls.created.isMocked, true);
  assert.deepEqual(calls.removed, []);
  assert.equal(attendance.isMocked, true);
  assert.equal(attendance.distanceMeters, 42);
});

test('createAttendance membuat pengajuan rewards untuk event layak', async () => {
  const { calls, dependencies } = createDependencies({
    eventRepository: {
      findEventById: async () => eventRow({ rewardsEligible: true }),
    },
  });

  const attendance = await createAttendance(
    {
      userId: OWNER_ID,
      role: 'WARGA',
      input: validInput(),
      photo: { filename: FILENAME },
      now: NOW,
    },
    dependencies,
  );

  assert.deepEqual(calls.rewardCreations, [
    { attendanceId: ATTENDANCE_ID, userId: OWNER_ID, eventId: EVENT_ID },
  ]);
  assert.deepEqual(calls.removed, []);
});

test('createAttendance tetap berhasil bila pengajuan rewards gagal dibuat', async () => {
  const { calls, dependencies } = createDependencies({
    eventRepository: {
      findEventById: async () => eventRow({ rewardsEligible: true }),
    },
    rewards: {
      createContribution: async () => {
        throw new Error('koneksi rewards terputus');
      },
    },
  });

  const attendance = await createAttendance(
    {
      userId: OWNER_ID,
      role: 'WARGA',
      input: validInput(),
      photo: { filename: FILENAME },
      now: NOW,
    },
    dependencies,
  );

  assert.equal(attendance.id, ATTENDANCE_ID);
  assert.deepEqual(calls.removed, []);
});

test('createAttendance mengizinkan jarak tepat 100 meter', async () => {
  const { calls, dependencies } = createDependencies({ distanceFn: () => 100 });

  const attendance = await createAttendance(
    {
      userId: OWNER_ID,
      role: 'WARGA',
      input: validInput(),
      photo: { filename: FILENAME },
      now: NOW,
    },
    dependencies,
  );

  assert.equal(attendance.distanceMeters, 100);
  assert.deepEqual(calls.removed, []);
});

test('createAttendance menolak jarak lebih dari 100 meter dengan 403 dan menghapus foto', async () => {
  const { calls, dependencies } = createDependencies({
    distanceFn: () => 100.01,
  });

  await assert.rejects(
    () => createAttendance(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        input: validInput(),
        photo: { filename: FILENAME },
        now: NOW,
      },
      dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      assert.match(error.message, /di luar radius/);
      return true;
    },
  );

  assert.deepEqual(calls.removed, [FILENAME]);
});

test('createAttendance memakai haversine asli untuk titik dekat dan jauh', async () => {
  const inside = createDependencies({ distanceFn: undefined });
  delete inside.dependencies.distanceFn;

  const near = await createAttendance(
    {
      userId: OWNER_ID,
      role: 'WARGA',
      // Sekitar 55 meter ke utara titik kegiatan.
      input: validInput({ latitude: -6.1944 + 55 / 111320 }),
      photo: { filename: FILENAME },
      now: NOW,
    },
    inside.dependencies,
  );
  assert.ok(near.distanceMeters <= 100, String(near.distanceMeters));

  const outside = createDependencies({ distanceFn: undefined });
  delete outside.dependencies.distanceFn;

  await assert.rejects(
    () => createAttendance(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        // Sekitar 300 meter dari titik kegiatan.
        input: validInput({ latitude: -6.1944 + 300 / 111320 }),
        photo: { filename: FILENAME },
        now: NOW,
      },
      outside.dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
});

test('createAttendance menolak event tanpa koordinat dengan 409 dan menghapus foto', async () => {
  const { calls, dependencies } = createDependencies({
    eventRepository: {
      findEventById: async () => eventRow({ latitude: null, longitude: null }),
    },
  });

  await assert.rejects(
    () => createAttendance(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        input: validInput(),
        photo: { filename: FILENAME },
        now: NOW,
      },
      dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );

  assert.deepEqual(calls.removed, [FILENAME]);
});

test('createAttendance menolak di luar jadwal kegiatan dengan 409', async () => {
  const { calls, dependencies } = createDependencies();

  await assert.rejects(
    () => createAttendance(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        input: validInput(),
        photo: { filename: FILENAME },
        now: new Date('2026-12-12T12:00:00Z'),
      },
      dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );

  assert.deepEqual(calls.removed, [FILENAME]);
});

test('createAttendance menolak event tidak ditemukan dengan 404 dan menghapus foto', async () => {
  const { calls, dependencies } = createDependencies({
    eventRepository: { findEventById: async () => null },
  });

  await assert.rejects(
    () => createAttendance(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        input: validInput(),
        photo: { filename: FILENAME },
        now: NOW,
      },
      dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );

  assert.deepEqual(calls.removed, [FILENAME]);
});

test('createAttendance menolak peran selain warga dengan 403 dan menghapus foto', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR', 'PETUGAS_KEAMANAN', 'BENDAHARA']) {
    const { calls, dependencies } = createDependencies();

    await assert.rejects(
      () => createAttendance(
        {
          userId: 'staff-1',
          role,
          input: validInput(),
          photo: { filename: FILENAME },
          now: NOW,
        },
        dependencies,
      ),
      (error) => {
        assert.equal(error.statusCode, 403, role);
        return true;
      },
    );

    assert.deepEqual(calls.removed, [FILENAME], role);
  }
});

test('createAttendance menolak tanpa foto dengan 400', async () => {
  const { dependencies } = createDependencies();

  await assert.rejects(
    () => createAttendance(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        input: validInput(),
        photo: null,
        now: NOW,
      },
      dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 400);
      return true;
    },
  );
});

test('createAttendance mengubah duplikasi (23505) menjadi 409 dan menghapus foto', async () => {
  const { calls, dependencies } = createDependencies({
    attendanceRepository: {
      createAttendance: async () => {
        const error = new Error('duplicate key');
        error.code = '23505';
        throw error;
      },
    },
  });

  await assert.rejects(
    () => createAttendance(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        input: validInput(),
        photo: { filename: FILENAME },
        now: NOW,
      },
      dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      assert.match(error.message, /sudah melakukan absensi/);
      return true;
    },
  );

  assert.deepEqual(calls.removed, [FILENAME]);
});

test('createAttendance menghapus foto bila database gagal selain duplikasi', async () => {
  const { calls, dependencies } = createDependencies({
    attendanceRepository: {
      createAttendance: async () => {
        throw new Error('koneksi database putus');
      },
    },
  });

  await assert.rejects(
    () => createAttendance(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        input: validInput(),
        photo: { filename: FILENAME },
        now: NOW,
      },
      dependencies,
    ),
    /koneksi database putus/,
  );

  assert.deepEqual(calls.removed, [FILENAME]);
});

test('listAttendances warga hanya meminta absensinya sendiri', async () => {
  const { calls, dependencies } = createDependencies();

  const result = await listAttendances(
    { userId: OWNER_ID, role: 'WARGA' },
    dependencies.attendanceRepository,
  );

  assert.equal(calls.findAttendancesByUser, 1);
  assert.equal(calls.findAllAttendances, 0);
  assert.equal(result.total, 1);
});

test('listAttendances KETUA_RT/KOORDINATOR/PETUGAS_KEAMANAN melihat semua', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR', 'PETUGAS_KEAMANAN']) {
    const { calls, dependencies } = createDependencies();

    await listAttendances(
      { userId: 'staff-1', role },
      dependencies.attendanceRepository,
    );

    assert.equal(calls.findAllAttendances, 1, role);
    assert.equal(calls.findAttendancesByUser, 0, role);
  }
});

test('getAttendancePhoto mengizinkan pemilik dan petugas, menolak warga lain', async () => {
  const { dependencies } = createDependencies();
  const repository = dependencies.attendanceRepository;

  const own = await getAttendancePhoto(
    { userId: OWNER_ID, role: 'WARGA', attendanceId: ATTENDANCE_ID },
    repository,
  );
  assert.ok(own.filePath.endsWith(FILENAME));

  const staff = await getAttendancePhoto(
    { userId: 'petugas-1', role: 'PETUGAS_KEAMANAN', attendanceId: ATTENDANCE_ID },
    repository,
  );
  assert.ok(staff.filePath.endsWith(FILENAME));

  await assert.rejects(
    () => getAttendancePhoto(
      { userId: OTHER_ID, role: 'WARGA', attendanceId: ATTENDANCE_ID },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
});

test('getAttendancePhoto menolak absensi yang tidak ditemukan', async () => {
  const { dependencies } = createDependencies({
    attendanceRepository: { findAttendanceById: async () => null },
  });

  await assert.rejects(
    () => getAttendancePhoto(
      { userId: OWNER_ID, role: 'WARGA', attendanceId: ATTENDANCE_ID },
      dependencies.attendanceRepository,
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});

test('getAttendancePhoto menolak path foto yang tidak aman', async () => {
  const { dependencies } = createDependencies({
    attendanceRepository: {
      findAttendanceById: async () =>
        attendanceRow({ fotoSelfie: '../secret.jpg' }),
    },
  });

  await assert.rejects(
    () => getAttendancePhoto(
      { userId: OWNER_ID, role: 'WARGA', attendanceId: ATTENDANCE_ID },
      dependencies.attendanceRepository,
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});
