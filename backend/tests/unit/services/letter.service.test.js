import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createLetterRequest,
  formatLetter,
  getLetter,
  listLetterTypes,
  listLetters,
  updateLetterStatus,
} from '../../../src/services/letter.service.js';

const OWNER_ID = '11111111-1111-4111-8111-111111111111';

function letterRow(overrides = {}) {
  return {
    id: '91111111-1111-4111-8111-111111111102',
    userId: OWNER_ID,
    jenisSurat: 'Surat Pengantar RT',
    keperluan: 'Untuk persyaratan administrasi sekolah anak.',
    status: 'PENDING',
    createdAt: new Date('2026-12-09T08:00:00Z'),
    updatedAt: new Date('2026-12-09T08:00:00Z'),
    namaPemohon: 'Budi Santoso (Demo)',
    noHpPemohon: '081200000001',
    blokRumah: 'A',
    noRumah: '1',
    ...overrides,
  };
}

function createRepository(overrides = {}) {
  const calls = {
    findAllLetters: 0,
    findLettersByUser: 0,
    findLetterById: 0,
    createLetter: null,
    updateLetterStatus: [],
  };

  const repository = {
    calls,
    findAllLetters: async () => {
      calls.findAllLetters += 1;
      return [letterRow()];
    },
    findLettersByUser: async () => {
      calls.findLettersByUser += 1;
      return [letterRow()];
    },
    findLetterById: async () => {
      calls.findLetterById += 1;
      return letterRow();
    },
    createLetter: async (data) => {
      calls.createLetter = data;
      return letterRow({ jenisSurat: data.jenisSurat });
    },
    updateLetterStatus: async (id, status) => {
      calls.updateLetterStatus.push({ id, status });
      return letterRow({ id, status });
    },
    ...overrides,
  };

  return repository;
}

test('formatLetter menghasilkan kode tampilan, label, dan data pemohon', () => {
  const letter = formatLetter(letterRow());

  assert.equal(letter.kodePengajuan, 'ES-91111111');
  assert.equal(letter.statusLabel, 'Menunggu Verifikasi');
  assert.equal(letter.isFinal, false);
  assert.equal(letter.namaPemohon, 'Budi Santoso (Demo)');
  assert.equal(letter.noHpPemohon, '081200000001');
  assert.equal(letter.createdAt, '2026-12-09T08:00:00.000Z');
});

test('formatLetter menandai status selesai dan ditolak sebagai final', () => {
  assert.equal(formatLetter(letterRow({ status: 'SELESAI' })).isFinal, true);
  assert.equal(formatLetter(letterRow({ status: 'DITOLAK' })).isFinal, true);
});

test('listLetterTypes mengembalikan lima kategori yang dipakai form', () => {
  const { types } = listLetterTypes();

  assert.equal(types.length, 5);
  assert.equal(types[0].jenisSurat, 'Surat Pengantar RT');
  assert.ok(types.every((type) => type.deskripsi.length > 0));
});

test('listLetters warga hanya meminta pengajuan miliknya', async () => {
  const repository = createRepository();

  const result = await listLetters(
    { userId: OWNER_ID, role: 'WARGA' },
    repository,
  );

  assert.equal(repository.calls.findLettersByUser, 1);
  assert.equal(repository.calls.findAllLetters, 0);
  assert.equal(result.total, 1);
});

test('listLetters Ketua RT dan Koordinator melihat seluruh pengajuan', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR']) {
    const repository = createRepository();

    await listLetters({ userId: 'pengurus-1', role }, repository);

    assert.equal(
      repository.calls.findAllLetters,
      1,
      `role ${role} harus melihat semua pengajuan`,
    );
    assert.equal(repository.calls.findLettersByUser, 0);
  }
});

test('listLetters bendahara dan petugas keamanan tetap melihat miliknya', async () => {
  for (const role of ['BENDAHARA', 'PETUGAS_KEAMANAN']) {
    const repository = createRepository();

    await listLetters({ userId: OWNER_ID, role }, repository);

    assert.equal(repository.calls.findLettersByUser, 1);
    assert.equal(repository.calls.findAllLetters, 0);
  }
});

test('listLetters menolak permintaan tanpa userId', async () => {
  await assert.rejects(
    () => listLetters({ role: 'WARGA' }, createRepository()),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});

test('getLetter pemilik dapat membuka detail pengajuannya', async () => {
  const letter = await getLetter(
    { userId: OWNER_ID, role: 'WARGA', letterId: 'letter-1' },
    createRepository(),
  );

  assert.equal(letter.id, '91111111-1111-4111-8111-111111111102');
});

test('getLetter Ketua RT dapat membuka pengajuan warga lain', async () => {
  const letter = await getLetter(
    { userId: 'ketua-1', role: 'KETUA_RT', letterId: 'letter-1' },
    createRepository(),
  );

  assert.equal(letter.namaPemohon, 'Budi Santoso (Demo)');
});

test('getLetter menolak warga lain atas pengajuan bukan miliknya', async () => {
  await assert.rejects(
    () => getLetter(
      { userId: 'warga-2', role: 'WARGA', letterId: 'letter-1' },
      createRepository(),
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
});

test('getLetter mengembalikan 404 bila pengajuan tidak ada', async () => {
  await assert.rejects(
    () => getLetter(
      { userId: OWNER_ID, role: 'WARGA', letterId: 'letter-1' },
      createRepository({ findLetterById: async () => null }),
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});

test('createLetterRequest menyimpan pengajuan milik warga', async () => {
  const repository = createRepository();

  const letter = await createLetterRequest(
    {
      userId: OWNER_ID,
      role: 'WARGA',
      input: {
        jenisSurat: 'Surat Keterangan Domisili',
        keperluan: 'Untuk membuka rekening bank.',
      },
    },
    repository,
  );

  assert.equal(repository.calls.createLetter.userId, OWNER_ID);
  assert.equal(
    repository.calls.createLetter.jenisSurat,
    'Surat Keterangan Domisili',
  );
  assert.equal(letter.status, 'PENDING');
});

test('createLetterRequest menolak peran selain warga', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR', 'BENDAHARA']) {
    await assert.rejects(
      () => createLetterRequest(
        {
          userId: OWNER_ID,
          role,
          input: {
            jenisSurat: 'Surat Pengantar RT',
            keperluan: 'Untuk administrasi sekolah anak.',
          },
        },
        createRepository(),
      ),
      (error) => {
        assert.equal(error.statusCode, 403);
        return true;
      },
    );
  }
});

test('updateLetterStatus Ketua RT dapat memproses pengajuan', async () => {
  const repository = createRepository();

  const letter = await updateLetterStatus(
    {
      userId: 'ketua-1',
      role: 'KETUA_RT',
      letterId: '91111111-1111-4111-8111-111111111102',
      status: 'DIPROSES',
    },
    repository,
  );

  assert.equal(repository.calls.updateLetterStatus.length, 1);
  assert.equal(repository.calls.updateLetterStatus[0].status, 'DIPROSES');
  assert.equal(letter.statusLabel, 'Sedang Diproses');
});

test('updateLetterStatus Ketua RT dapat menolak pengajuan', async () => {
  const repository = createRepository();

  const letter = await updateLetterStatus(
    {
      userId: 'ketua-1',
      role: 'KETUA_RT',
      letterId: '91111111-1111-4111-8111-111111111102',
      status: 'DITOLAK',
    },
    repository,
  );

  assert.equal(letter.status, 'DITOLAK');
  assert.equal(letter.isFinal, true);
});

test('updateLetterStatus menolak Koordinator dan warga', async () => {
  for (const role of ['KOORDINATOR', 'WARGA']) {
    const repository = createRepository();

    await assert.rejects(
      () => updateLetterStatus(
        {
          userId: 'user-1',
          role,
          letterId: '91111111-1111-4111-8111-111111111102',
          status: 'DIPROSES',
        },
        repository,
      ),
      (error) => {
        assert.equal(error.statusCode, 403);
        return true;
      },
    );

    assert.equal(repository.calls.updateLetterStatus.length, 0);
  }
});

test('updateLetterStatus menolak status yang sama', async () => {
  const repository = createRepository();

  await assert.rejects(
    () => updateLetterStatus(
      {
        userId: 'ketua-1',
        role: 'KETUA_RT',
        letterId: '91111111-1111-4111-8111-111111111102',
        status: 'PENDING',
      },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );

  assert.equal(repository.calls.updateLetterStatus.length, 0);
});

test('updateLetterStatus menolak transisi dari status final', async () => {
  for (const status of ['SELESAI', 'DITOLAK']) {
    const repository = createRepository({
      findLetterById: async () => letterRow({ status }),
    });

    await assert.rejects(
      () => updateLetterStatus(
        {
          userId: 'ketua-1',
          role: 'KETUA_RT',
          letterId: '91111111-1111-4111-8111-111111111102',
          status: 'DIPROSES',
        },
        repository,
      ),
      (error) => {
        assert.equal(error.statusCode, 409);
        return true;
      },
    );
  }
});

test('updateLetterStatus mengembalikan 404 bila pengajuan tidak ada', async () => {
  await assert.rejects(
    () => updateLetterStatus(
      {
        userId: 'ketua-1',
        role: 'KETUA_RT',
        letterId: '91111111-1111-4111-8111-111111111102',
        status: 'DIPROSES',
      },
      createRepository({ findLetterById: async () => null }),
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});
