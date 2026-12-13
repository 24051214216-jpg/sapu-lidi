import assert from 'node:assert/strict';
import test from 'node:test';

import {
  addAspirationComment,
  createAspiration,
  deleteAspiration,
  formatAspiration,
  getAspirationDetail,
  listAspirations,
  supportAspiration,
  unsupportAspiration,
  updateAspiration,
  updateAspirationStatus,
} from '../../../src/services/aspiration.service.js';

const OWNER_ID = '11111111-1111-4111-8111-111111111111';
const OTHER_ID = '11111111-1111-4111-8111-111111111191';
const KETUA_ID = '11111111-1111-4111-8111-111111111112';
const ASPIRATION_ID = '91111111-1111-4111-8111-111111111101';

function aspirationRow(overrides = {}) {
  return {
    id: ASPIRATION_ID,
    userId: OWNER_ID,
    judul: 'Penambahan Titik Lampu Jalan LED',
    isi: 'Gang 3 cukup gelap saat malam hari dan rawan bagi warga.',
    kategori: 'Fasilitas Umum',
    status: 'DIAJUKAN',
    gambarUrl: null,
    gambarCaption: null,
    tanggapan: null,
    tanggapanOleh: null,
    createdAt: new Date('2026-12-10T08:00:00Z'),
    updatedAt: new Date('2026-12-10T08:00:00Z'),
    namaPengaju: 'Budi Santoso (Demo)',
    blokRumah: 'A',
    noRumah: '1',
    supportCount: 2,
    commentCount: 1,
    viewerSupported: false,
    ...overrides,
  };
}

function validInput(overrides = {}) {
  return {
    judul: 'Penambahan Titik Lampu Jalan LED',
    isi: 'Gang 3 cukup gelap saat malam hari dan rawan bagi warga.',
    kategori: 'Fasilitas Umum',
    ...overrides,
  };
}

function createDependencies(overrides = {}) {
  const calls = {
    findAspirations: null,
    counts: 0,
    created: null,
    updated: [],
    historyInserted: [],
    supportAdded: [],
    supportRemoved: [],
    commentCreated: null,
    deleted: 0,
    transactions: 0,
  };

  const repository = {
    findAspirations: async (params) => {
      calls.findAspirations = params;
      return [aspirationRow()];
    },
    countAspirations: async () => {
      calls.counts += 1;
      return { total: 3, diproses: 1, selesai: 1 };
    },
    findAspirationById: async (id, viewerUserId) =>
      aspirationRow({ id, viewerSupported: viewerUserId === OTHER_ID }),
    findAspirationForUpdate: async (id) => aspirationRow({ id }),
    findCommentsByAspiration: async () => [
      {
        id: '93111111-1111-4111-8111-111111111101',
        aspirationId: ASPIRATION_ID,
        userId: KETUA_ID,
        isi: 'Usulan diterima dan dibahas.',
        createdAt: new Date('2026-12-11T08:00:00Z'),
        namaKomentator: 'Ketua RT (Demo)',
        blokRumah: 'A',
        noRumah: '2',
      },
    ],
    createAspiration: async (data) => {
      calls.created = data;
      return aspirationRow({ ...data, id: ASPIRATION_ID });
    },
    updateAspiration: async (id, data) => {
      calls.updated.push({ id, data });
      return aspirationRow({ id, ...data });
    },
    softDeleteAspiration: async () => {
      calls.deleted += 1;
      return true;
    },
    findSupport: async () => null,
    addSupport: async (aspirationId, userId) => {
      calls.supportAdded.push({ aspirationId, userId });
    },
    removeSupport: async (aspirationId, userId) => {
      calls.supportRemoved.push({ aspirationId, userId });
      return true;
    },
    createComment: async (data) => {
      calls.commentCreated = data;
      return {
        id: '93111111-1111-4111-8111-111111111102',
        ...data,
        createdAt: new Date('2026-12-12T08:00:00Z'),
        namaKomentator: 'Budi Santoso (Demo)',
        blokRumah: 'A',
        noRumah: '1',
      };
    },
    insertStatusHistory: async (data) => {
      calls.historyInserted.push(data);
    },
    findStatusHistory: async () => [],
    updateAspirationStatus: async (id, status, extra) => {
      calls.updated.push({ id, status, extra });
      return aspirationRow({
        id,
        status,
        tanggapan: extra?.tanggapan ?? null,
        tanggapanOleh: extra?.tanggapanOleh ?? null,
      });
    },
    ...overrides.repository,
  };

  const userRepository = {
    findUserById: async () => ({ id: KETUA_ID, nama: 'Ketua RT (Demo)' }),
    ...(overrides.userRepository ?? {}),
  };

  const transactionRunner = async (callback) => {
    calls.transactions += 1;
    return callback({ transaction: true });
  };

  return {
    calls,
    dependencies: {
      aspirationRepository: repository,
      userRepository,
      transactionRunner:
        overrides.transactionRunner ?? transactionRunner,
    },
    repository,
  };
}

test('formatAspiration menghasilkan label status dan hitungan', () => {
  const aspiration = formatAspiration(aspirationRow());

  assert.equal(aspiration.status, 'DIAJUKAN');
  assert.equal(aspiration.statusLabel, 'Ditinjau Pengurus');
  assert.equal(aspiration.supportCount, 2);
  assert.equal(aspiration.commentCount, 1);
  assert.equal(aspiration.viewerSupported, false);
  assert.equal(aspiration.namaPengaju, 'Budi Santoso (Demo)');

  assert.equal(
    formatAspiration(aspirationRow({ status: 'SELESAI' })).statusLabel,
    'Selesai Terealisasi',
  );
});

test('listAspirations meneruskan filter dan menghitung statistik', async () => {
  const { calls, repository } = createDependencies();

  const result = await listAspirations(
    {
      userId: OWNER_ID,
      kategori: 'Kebersihan',
      q: 'selokan',
      mineOnly: false,
      limit: 10,
    },
    repository,
  );

  assert.equal(calls.findAspirations.viewerUserId, OWNER_ID);
  assert.equal(calls.findAspirations.kategori, 'Kebersihan');
  assert.equal(calls.findAspirations.q, 'selokan');
  assert.deepEqual(result.counts, {
    diusulkan: 3,
    diproses: 1,
    selesai: 1,
  });
});

test('getAspirationDetail menyertakan komentar', async () => {
  const { repository } = createDependencies();

  const result = await getAspirationDetail(
    { userId: OWNER_ID, aspirationId: ASPIRATION_ID },
    repository,
  );

  assert.equal(result.aspiration.id, ASPIRATION_ID);
  assert.equal(result.comments.length, 1);
  assert.equal(result.comments[0].namaKomentator, 'Ketua RT (Demo)');
});

test('createAspiration warga menyimpan usulan DIAJUKAN beserta jejak awal', async () => {
  const { calls, dependencies } = createDependencies();

  const aspiration = await createAspiration(
    { userId: OWNER_ID, role: 'WARGA', input: validInput() },
    dependencies,
  );

  assert.equal(calls.created.userId, OWNER_ID);
  assert.equal(aspiration.status, 'DIAJUKAN');
  assert.equal(calls.historyInserted.length, 1);
  assert.equal(calls.historyInserted[0].toStatus, 'DIAJUKAN');
  assert.equal(calls.historyInserted[0].fromStatus, null);
  assert.equal(calls.transactions, 1);
});

test('createAspiration menolak peran selain warga', async () => {
  const { dependencies } = createDependencies();

  await assert.rejects(
    () => createAspiration(
      { userId: KETUA_ID, role: 'KETUA_RT', input: validInput() },
      dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
});

test('updateAspiration pemilik dapat mengubah miliknya yang DIAJUKAN', async () => {
  const { repository } = createDependencies();

  const aspiration = await updateAspiration(
    {
      userId: OWNER_ID,
      role: 'WARGA',
      aspirationId: ASPIRATION_ID,
      input: { judul: 'Judul Revisi Usulan' },
    },
    repository,
  );

  assert.equal(aspiration.judul, 'Judul Revisi Usulan');
});

test('updateAspiration warga lain ditolak (403)', async () => {
  const { repository } = createDependencies();

  await assert.rejects(
    () => updateAspiration(
      {
        userId: OTHER_ID,
        role: 'WARGA',
        aspirationId: ASPIRATION_ID,
        input: { judul: 'Judul Bajakan' },
      },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
});

test('updateAspiration pemilik tidak dapat mengubah yang sudah diproses', async () => {
  const { repository } = createDependencies({
    repository: {
      findAspirationById: async (id) =>
        aspirationRow({ id, status: 'DIPROSES' }),
    },
  });

  await assert.rejects(
    () => updateAspiration(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        aspirationId: ASPIRATION_ID,
        input: { judul: 'Judul Revisi Usulan' },
      },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
});

test('supportAspiration mencatat dukungan baru', async () => {
  const { calls, repository } = createDependencies();

  const aspiration = await supportAspiration(
    { userId: OTHER_ID, aspirationId: ASPIRATION_ID },
    repository,
  );

  assert.equal(calls.supportAdded.length, 1);
  assert.equal(calls.supportAdded[0].userId, OTHER_ID);
  assert.equal(aspiration.viewerSupported, true);
});

test('supportAspiration menolak dukungan ganda (409)', async () => {
  const { repository } = createDependencies({
    repository: {
      findSupport: async () => ({ id: 'support-1' }),
    },
  });

  await assert.rejects(
    () => supportAspiration(
      { userId: OWNER_ID, aspirationId: ASPIRATION_ID },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('supportAspiration mengubah pelanggaran unik (23505) menjadi 409', async () => {
  const { repository } = createDependencies({
    repository: {
      addSupport: async () => {
        const error = new Error('duplicate key');
        error.code = '23505';
        throw error;
      },
    },
  });

  await assert.rejects(
    () => supportAspiration(
      { userId: OWNER_ID, aspirationId: ASPIRATION_ID },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('unsupportAspiration membatalkan dukungan sendiri', async () => {
  const { calls, repository } = createDependencies();

  await unsupportAspiration(
    { userId: OWNER_ID, aspirationId: ASPIRATION_ID },
    repository,
  );

  assert.equal(calls.supportRemoved.length, 1);
});

test('addAspirationComment mencatat komentar dengan identitas pencatat', async () => {
  const { calls, repository } = createDependencies();

  const comment = await addAspirationComment(
    {
      userId: OWNER_ID,
      aspirationId: ASPIRATION_ID,
      input: { isi: 'Setuju, gang 3 memang gelap pada malam hari.' },
    },
    repository,
  );

  assert.equal(calls.commentCreated.userId, OWNER_ID);
  assert.equal(comment.namaKomentator, 'Budi Santoso (Demo)');
});

test('addAspirationComment menolak komentar pada aspirasi ditolak', async () => {
  const { repository } = createDependencies({
    repository: {
      findAspirationById: async (id) =>
        aspirationRow({ id, status: 'DITOLAK' }),
    },
  });

  await assert.rejects(
    () => addAspirationComment(
      {
        userId: OWNER_ID,
        aspirationId: ASPIRATION_ID,
        input: { isi: 'Masih bisa komentar?' },
      },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('updateAspirationStatus Ketua menerbitkan jejak dan tanggapan dalam transaksi', async () => {
  const { calls, dependencies } = createDependencies();

  const aspiration = await updateAspirationStatus(
    {
      userId: KETUA_ID,
      role: 'KETUA_RT',
      aspirationId: ASPIRATION_ID,
      status: 'DIPROSES',
      tanggapan: 'Usulan disetujui dan dijadwalkan.',
    },
    dependencies,
  );

  assert.equal(aspiration.status, 'DIPROSES');
  assert.equal(aspiration.tanggapanOleh, 'Ketua RT (Demo)');
  assert.equal(calls.historyInserted.length, 1);
  assert.equal(calls.historyInserted[0].fromStatus, 'DIAJUKAN');
  assert.equal(calls.historyInserted[0].changedBy, KETUA_ID);
  assert.equal(calls.transactions, 1);
});

test('updateAspirationStatus menolak selain Ketua RT dan transisi tidak sah', async () => {
  const { dependencies } = createDependencies();

  await assert.rejects(
    () => updateAspirationStatus(
      {
        userId: 'koor-1',
        role: 'KOORDINATOR',
        aspirationId: ASPIRATION_ID,
        status: 'DIPROSES',
      },
      dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );

  const final = createDependencies({
    repository: {
      findAspirationForUpdate: async (id) =>
        aspirationRow({ id, status: 'SELESAI' }),
    },
  });

  await assert.rejects(
    () => updateAspirationStatus(
      {
        userId: KETUA_ID,
        role: 'KETUA_RT',
        aspirationId: ASPIRATION_ID,
        status: 'DITOLAK',
      },
      final.dependencies,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('deleteAspiration pemilik pada DIAJUKAN dan Ketua pada semua status', async () => {
  const own = createDependencies();
  await deleteAspiration(
    { userId: OWNER_ID, role: 'WARGA', aspirationId: ASPIRATION_ID },
    own.repository,
  );
  assert.equal(own.calls.deleted, 1);

  const outsider = createDependencies();
  await assert.rejects(
    () => deleteAspiration(
      { userId: OTHER_ID, role: 'WARGA', aspirationId: ASPIRATION_ID },
      outsider.repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
  assert.equal(outsider.calls.deleted, 0);
});
