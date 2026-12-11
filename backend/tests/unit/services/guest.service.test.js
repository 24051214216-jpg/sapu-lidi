import assert from 'node:assert/strict';
import test from 'node:test';

import {
  checkoutGuest,
  createGuestReport,
  formatGuest,
  listGuests,
  maskNik,
} from '../../../src/services/guest.service.js';

function guestRow(overrides = {}) {
  return {
    id: 'a1111111-1111-4111-8111-111111111101',
    userId: '11111111-1111-4111-8111-111111111111',
    namaTamu: 'Siti Rahmawati',
    nikTamu: '3174012345670001',
    hubungan: 'Keluarga / Kerabat Kandung',
    tglMulai: new Date('2026-12-10T00:00:00'),
    tglSelesai: new Date('2026-12-13T00:00:00'),
    status: 'MENGINAP',
    createdAt: new Date('2026-12-10T08:00:00'),
    namaPelapor: 'Budi Santoso (Demo)',
    blokRumah: 'A',
    noRumah: '1',
    ...overrides,
  };
}

function createRepository(overrides = {}) {
  const calls = {
    findAllGuests: 0,
    findGuestsByUser: 0,
    updateGuestStatus: [],
  };

  const repository = {
    calls,
    findAllGuests: async () => {
      calls.findAllGuests += 1;
      return [guestRow()];
    },
    findGuestsByUser: async () => {
      calls.findGuestsByUser += 1;
      return [guestRow()];
    },
    findGuestById: async () => guestRow(),
    createGuest: async (data) => guestRow({
      namaTamu: data.namaTamu,
      nikTamu: data.nikTamu,
      hubungan: data.hubungan,
    }),
    updateGuestStatus: async (id, status) => {
      calls.updateGuestStatus.push({ id, status });
      return guestRow({ status });
    },
    ...overrides,
  };

  return repository;
}

test('maskNik menyisakan empat digit awal dan akhir', () => {
  assert.equal(maskNik('3174012345670001'), '3174********0001');
  assert.equal(maskNik('123'), '***');
});

test('formatGuest menghitung durasi, label status, dan tanggal', () => {
  const guest = formatGuest(guestRow());

  assert.equal(guest.tglMulai, '2026-12-10');
  assert.equal(guest.tglSelesai, '2026-12-13');
  assert.equal(guest.durasi, 3);
  assert.equal(guest.statusLabel, 'Menginap');
  assert.equal(guest.isActive, true);
  assert.equal(guest.nikTamuMasked, '3174********0001');
  assert.equal(guest.namaPelapor, 'Budi Santoso (Demo)');
});

test('listGuests warga hanya meminta tamu miliknya', async () => {
  const repository = createRepository();

  const result = await listGuests(
    { userId: 'user-1', role: 'WARGA' },
    repository,
  );

  assert.equal(repository.calls.findGuestsByUser, 1);
  assert.equal(repository.calls.findAllGuests, 0);
  assert.equal(result.total, 1);
  assert.equal(result.guests[0].namaTamu, 'Siti Rahmawati');
});

test('listGuests pengurus dan petugas keamanan melihat semua tamu', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR', 'PETUGAS_KEAMANAN']) {
    const repository = createRepository();

    await listGuests({ userId: 'user-1', role }, repository);

    assert.equal(
      repository.calls.findAllGuests,
      1,
      `role ${role} harus melihat semua tamu`,
    );
    assert.equal(repository.calls.findGuestsByUser, 0);
  }
});

test('listGuests bendahara diperlakukan seperti warga biasa', async () => {
  const repository = createRepository();

  await listGuests({ userId: 'user-1', role: 'BENDAHARA' }, repository);

  assert.equal(repository.calls.findGuestsByUser, 1);
  assert.equal(repository.calls.findAllGuests, 0);
});

test('listGuests menolak permintaan tanpa userId', async () => {
  await assert.rejects(
    () => listGuests({ role: 'WARGA' }, createRepository()),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});

test('createGuestReport menyimpan laporan milik warga yang login', async () => {
  let received = null;
  const repository = createRepository({
    createGuest: async (data) => {
      received = data;
      return guestRow({ namaTamu: data.namaTamu });
    },
  });

  const guest = await createGuestReport({
    userId: 'user-1',
    role: 'WARGA',
    input: {
      namaTamu: 'Andi Wijaya',
      nikTamu: '3174012345670002',
      hubungan: 'Teman / Rekan Kerja',
      tglMulai: '2026-12-20',
      tglSelesai: '2026-12-21',
    },
  }, repository);

  assert.equal(received.userId, 'user-1');
  assert.equal(received.tglMulai, '2026-12-20');
  assert.equal(guest.namaTamu, 'Andi Wijaya');
  assert.equal(guest.statusLabel, 'Menginap');
});

test('createGuestReport menolak peran selain warga', async () => {
  await assert.rejects(
    () => createGuestReport({
      userId: 'user-1',
      role: 'PETUGAS_KEAMANAN',
      input: {
        namaTamu: 'Andi Wijaya',
        nikTamu: '3174012345670002',
        hubungan: 'Lainnya',
        tglMulai: '2026-12-20',
        tglSelesai: '2026-12-21',
      },
    }, createRepository()),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
});

test('checkoutGuest pemilik dapat menandai tamu selesai', async () => {
  const repository = createRepository({
    findGuestById: async () => guestRow({
      userId: 'user-1',
      status: 'MENGINAP',
    }),
  });

  const guest = await checkoutGuest(
    { userId: 'user-1', role: 'WARGA', guestId: 'guest-1' },
    repository,
  );

  assert.equal(repository.calls.updateGuestStatus.length, 1);
  assert.equal(repository.calls.updateGuestStatus[0].status, 'SELESAI');
  assert.equal(guest.status, 'SELESAI');
  assert.equal(guest.isActive, false);
});

test('checkoutGuest petugas keamanan dapat menandai tamu warga lain', async () => {
  const repository = createRepository({
    findGuestById: async () => guestRow({
      userId: 'user-2',
      status: 'MENGINAP',
    }),
  });

  const guest = await checkoutGuest(
    { userId: 'petugas-1', role: 'PETUGAS_KEAMANAN', guestId: 'guest-1' },
    repository,
  );

  assert.equal(guest.status, 'SELESAI');
});

test('checkoutGuest menolak warga lain atas tamu bukan miliknya', async () => {
  const repository = createRepository({
    findGuestById: async () => guestRow({
      userId: 'user-2',
      status: 'MENGINAP',
    }),
  });

  await assert.rejects(
    () => checkoutGuest(
      { userId: 'user-1', role: 'WARGA', guestId: 'guest-1' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );

  assert.equal(repository.calls.updateGuestStatus.length, 0);
});

test('checkoutGuest mengembalikan 404 untuk tamu yang tidak ada', async () => {
  const repository = createRepository({
    findGuestById: async () => null,
  });

  await assert.rejects(
    () => checkoutGuest(
      { userId: 'user-1', role: 'WARGA', guestId: 'guest-1' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});

test('checkoutGuest menolak kunjungan yang sudah selesai', async () => {
  const repository = createRepository({
    findGuestById: async () => guestRow({
      userId: 'user-1',
      status: 'SELESAI',
    }),
  });

  await assert.rejects(
    () => checkoutGuest(
      { userId: 'user-1', role: 'WARGA', guestId: 'guest-1' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );

  assert.equal(repository.calls.updateGuestStatus.length, 0);
});
