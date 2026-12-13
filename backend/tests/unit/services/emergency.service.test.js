import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createSosRequest,
  formatSosRequest,
  getEmergencyContacts,
  listSosRequests,
  updateSosRequestStatus,
} from '../../../src/services/emergency.service.js';

const OWNER_ID = '11111111-1111-4111-8111-111111111111';
const OTHER_ID = '11111111-1111-4111-8111-111111111112';
const SOS_ID = '91111111-1111-4111-8111-111111111901';

function sosRow(overrides = {}) {
  return {
    id: SOS_ID,
    userId: OWNER_ID,
    kategori: 'Pos Ronda',
    latitude: -7.335,
    longitude: 112.74,
    status: 'MENUNGGU',
    createdAt: new Date('2026-12-12T08:00:00Z'),
    updatedAt: new Date('2026-12-12T08:00:00Z'),
    namaPelapor: 'Budi Santoso (Demo)',
    noHpPemohon: '081200000001',
    blokRumah: 'A',
    noRumah: '1',
    ...overrides,
  };
}

function createRepository(overrides = {}) {
  const calls = {
    findSosRequestsByUser: 0,
    findAllSosRequests: 0,
    findSosRequestById: 0,
    createSosRequest: null,
    updateSosRequestStatus: [],
  };

  return {
    calls,
    repository: {
      findSosRequestsByUser: async (userId) => {
        calls.findSosRequestsByUser += 1;
        assert.equal(userId, OWNER_ID);
        return [sosRow({ userId })];
      },
      findAllSosRequests: async () => {
        calls.findAllSosRequests += 1;
        return [sosRow(), sosRow({ id: '91111111-1111-4111-8111-111111111902', userId: OTHER_ID })];
      },
      findSosRequestById: async () => {
        calls.findSosRequestById += 1;
        return sosRow();
      },
      createSosRequest: async (data) => {
        calls.createSosRequest = data;
        return sosRow(data);
      },
      updateSosRequestStatus: async (id, status) => {
        calls.updateSosRequestStatus.push({ id, status });
        return sosRow({ id, status, updatedAt: new Date('2026-12-12T08:05:00Z') });
      },
      ...overrides,
    },
  };
}

test('formatSosRequest menghasilkan label status dan penanda final', () => {
  const waiting = formatSosRequest(sosRow());
  assert.equal(waiting.status, 'MENUNGGU');
  assert.equal(waiting.statusLabel, 'Menunggu');
  assert.equal(waiting.isFinal, false);
  assert.equal(waiting.kategori, 'Pos Ronda');
  assert.equal(waiting.namaPelapor, 'Budi Santoso (Demo)');

  const done = formatSosRequest(sosRow({ status: 'SELESAI' }));
  assert.equal(done.statusLabel, 'Selesai');
  assert.equal(done.isFinal, true);
});

test('formatSosRequest menampilkan waktu perubahan', () => {
  const sos = formatSosRequest(sosRow({ updatedAt: new Date('2026-12-12T09:30:00Z') }));
  assert.equal(sos.updatedAt, '2026-12-12T09:30:00.000Z');
});

test('listSosRequests warga hanya meminta laporan miliknya', async () => {
  const { calls, repository } = createRepository();

  const result = await listSosRequests(
    { userId: OWNER_ID, role: 'WARGA' },
    repository,
  );

  assert.equal(calls.findSosRequestsByUser, 1);
  assert.equal(calls.findAllSosRequests, 0);
  assert.equal(result.total, 1);
  assert.equal(result.sosRequests[0].userId, OWNER_ID);
});

test('listSosRequests KETUA_RT, KOORDINATOR, dan PETUGAS_KEAMANAN melihat semua', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR', 'PETUGAS_KEAMANAN']) {
    const { calls, repository } = createRepository();

    const result = await listSosRequests(
      { userId: 'staff-1', role },
      repository,
    );

    assert.equal(calls.findAllSosRequests, 1, role);
    assert.equal(calls.findSosRequestsByUser, 0, role);
    assert.equal(result.total, 2, role);
  }
});

test('listSosRequests BENDAHARA tidak melihat semua laporan', async () => {
  const { calls, repository } = createRepository();

  await listSosRequests({ userId: OWNER_ID, role: 'BENDAHARA' }, repository);

  assert.equal(calls.findSosRequestsByUser, 1);
  assert.equal(calls.findAllSosRequests, 0);
});

test('listSosRequests menolak permintaan tanpa userId', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => listSosRequests({ role: 'WARGA' }, repository),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});

test('createSosRequest menyimpan laporan warga dengan status MENUNGGU', async () => {
  const { calls, repository } = createRepository();

  const sos = await createSosRequest(
    {
      userId: OWNER_ID,
      role: 'WARGA',
      input: { kategori: 'Damkar & Warga', latitude: -7.335, longitude: 112.74 },
    },
    repository,
  );

  assert.equal(calls.createSosRequest.userId, OWNER_ID);
  assert.equal(calls.createSosRequest.kategori, 'Damkar & Warga');
  assert.equal(sos.status, 'MENUNGGU');
});

test('createSosRequest menolak peran selain warga', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR', 'PETUGAS_KEAMANAN', 'BENDAHARA']) {
    const { repository } = createRepository();

    await assert.rejects(
      () => createSosRequest(
        {
          userId: 'staff-1',
          role,
          input: { kategori: 'Pos Ronda', latitude: -7.3, longitude: 112.7 },
        },
        repository,
      ),
      (error) => {
        assert.equal(error.statusCode, 403, role);
        return true;
      },
    );
  }
});

test('createSosRequest menolak tanpa userId', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => createSosRequest(
      {
        role: 'WARGA',
        input: { kategori: 'Pos Ronda', latitude: -7.3, longitude: 112.7 },
      },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});

test('updateSosRequestStatus PETUGAS_KEAMANAN dapat memproses laporan', async () => {
  const { calls, repository } = createRepository();

  const sos = await updateSosRequestStatus(
    { userId: 'petugas-1', role: 'PETUGAS_KEAMANAN', sosId: SOS_ID, status: 'DIPROSES' },
    repository,
  );

  assert.equal(calls.updateSosRequestStatus.length, 1);
  assert.equal(sos.status, 'DIPROSES');
});

test('updateSosRequestStatus KETUA_RT dapat menyelesaikan laporan yang sedang diproses', async () => {
  const { repository } = createRepository({
    findSosRequestById: async () => sosRow({ status: 'DIPROSES' }),
  });

  const sos = await updateSosRequestStatus(
    { userId: 'ketua-1', role: 'KETUA_RT', sosId: SOS_ID, status: 'SELESAI' },
    repository,
  );

  assert.equal(sos.status, 'SELESAI');
  assert.equal(sos.isFinal, true);
});

test('updateSosRequestStatus menolak perubahan oleh KOORDINATOR dan warga', async () => {
  for (const role of ['KOORDINATOR', 'WARGA', 'BENDAHARA']) {
    const { repository } = createRepository();

    await assert.rejects(
      () => updateSosRequestStatus(
        { userId: 'x-1', role, sosId: SOS_ID, status: 'DIPROSES' },
        repository,
      ),
      (error) => {
        assert.equal(error.statusCode, 403, role);
        return true;
      },
    );
  }
});

test('updateSosRequestStatus menolak transisi MENUNGGU langsung ke SELESAI', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => updateSosRequestStatus(
      { userId: 'petugas-1', role: 'PETUGAS_KEAMANAN', sosId: SOS_ID, status: 'SELESAI' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('updateSosRequestStatus menolak transisi mundur DIPROSES ke MENUNGGU', async () => {
  const { repository } = createRepository({
    findSosRequestById: async () => sosRow({ status: 'DIPROSES' }),
  });

  await assert.rejects(
    () => updateSosRequestStatus(
      { userId: 'petugas-1', role: 'PETUGAS_KEAMANAN', sosId: SOS_ID, status: 'MENUNGGU' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('updateSosRequestStatus menolak perubahan pada laporan SELESAI', async () => {
  const { repository } = createRepository({
    findSosRequestById: async () => sosRow({ status: 'SELESAI' }),
  });

  await assert.rejects(
    () => updateSosRequestStatus(
      { userId: 'petugas-1', role: 'PETUGAS_KEAMANAN', sosId: SOS_ID, status: 'DIPROSES' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('updateSosRequestStatus menolak status yang sama', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => updateSosRequestStatus(
      { userId: 'petugas-1', role: 'PETUGAS_KEAMANAN', sosId: SOS_ID, status: 'MENUNGGU' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('updateSosRequestStatus menolak laporan yang tidak ditemukan', async () => {
  const { repository } = createRepository({
    findSosRequestById: async () => null,
  });

  await assert.rejects(
    () => updateSosRequestStatus(
      { userId: 'petugas-1', role: 'PETUGAS_KEAMANAN', sosId: SOS_ID, status: 'DIPROSES' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});

test('getEmergencyContacts meminta pengurus keamanan, ketua, dan koordinator', async () => {
  let requestedRoles = null;
  const repository = {
    findContactsByRoles: async (roles) => {
      requestedRoles = roles;
      return [
        {
          id: 'petugas-1',
          nama: 'Petugas Keamanan (Demo)',
          noHp: '081200000011',
          role: 'PETUGAS_KEAMANAN',
          blokRumah: 'A',
          noRumah: '3',
        },
        {
          id: 'ketua-1',
          nama: 'Ketua RT (Demo)',
          noHp: '081200000010',
          role: 'KETUA_RT',
          blokRumah: 'A',
          noRumah: '2',
        },
      ];
    },
  };

  const data = await getEmergencyContacts(repository);

  assert.deepEqual(requestedRoles, [
    'PETUGAS_KEAMANAN',
    'KETUA_RT',
    'KOORDINATOR',
  ]);
  assert.equal(data.contacts[0].roleLabel, 'Petugas Keamanan');
  assert.equal(data.contacts[1].noHp, '081200000010');
});
