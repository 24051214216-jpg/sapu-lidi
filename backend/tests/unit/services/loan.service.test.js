import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createLoanRequest,
  formatLoan,
  listLoans,
  updateLoanStatus,
} from '../../../src/services/loan.service.js';

const OWNER_ID = '11111111-1111-4111-8111-111111111111';
const ASSET_ID = '81111111-1111-4111-8111-111111111101';
const LOAN_ID = '82111111-1111-4111-8111-111111111101';
const NOW = new Date('2026-12-11T08:00:00Z');

function loanRow(overrides = {}) {
  return {
    id: LOAN_ID,
    assetId: ASSET_ID,
    userId: OWNER_ID,
    jumlahPinjam: 1,
    tanggalMulai: '2026-12-20',
    tanggalSelesai: '2026-12-22',
    status: 'DIAJUKAN',
    createdAt: new Date('2026-12-10T08:00:00Z'),
    updatedAt: new Date('2026-12-10T08:00:00Z'),
    namaAset: 'Tenda Lipat 3x3',
    kategori: 'Perlengkapan Acara',
    namaPemohon: 'Budi Santoso (Demo)',
    noHpPemohon: '081200000001',
    blokRumah: 'A',
    noRumah: '1',
    ...overrides,
  };
}

function assetRow(overrides = {}) {
  return {
    id: ASSET_ID,
    namaAset: 'Tenda Lipat 3x3',
    kategori: 'Perlengkapan Acara',
    kondisi: 'BAIK',
    stokTotal: 6,
    stokTersedia: 5,
    ...overrides,
  };
}

function createDependencies(overrides = {}) {
  const calls = {
    findAllLoans: 0,
    findLoansByUser: 0,
    findLoanForUpdate: 0,
    findAssetById: 0,
    findAssetForUpdate: 0,
    createLoan: null,
    updateLoanStatus: [],
    decrementAvailableStock: [],
    incrementAvailableStock: [],
    transactions: 0,
  };

  const loanRepository = {
    findAllLoans: async () => {
      calls.findAllLoans += 1;
      return [loanRow()];
    },
    findLoansByUser: async () => {
      calls.findLoansByUser += 1;
      return [loanRow()];
    },
    findLoanForUpdate: async () => {
      calls.findLoanForUpdate += 1;
      return loanRow();
    },
    createLoan: async (data) => {
      calls.createLoan = data;
      return loanRow({ ...data });
    },
    updateLoanStatus: async (id, status) => {
      calls.updateLoanStatus.push({ id, status });
      return loanRow({ id, status });
    },
  };

  const assetRepository = {
    findAssetById: async () => {
      calls.findAssetById += 1;
      return assetRow();
    },
    findAssetForUpdate: async () => {
      calls.findAssetForUpdate += 1;
      return assetRow();
    },
    decrementAvailableStock: async (id, amount) => {
      calls.decrementAvailableStock.push({ id, amount });
      return { stokTersedia: 5 - amount, stokTotal: 6 };
    },
    incrementAvailableStock: async (id, amount) => {
      calls.incrementAvailableStock.push({ id, amount });
      return { stokTersedia: 5 + amount, stokTotal: 6 };
    },
  };

  const transactionRunner = async (callback) => {
    calls.transactions += 1;
    return callback({ transaction: true });
  };

  return {
    calls,
    loanRepository: { ...loanRepository, ...overrides.loanRepository },
    assetRepository: { ...assetRepository, ...overrides.assetRepository },
    transactionRunner: overrides.transactionRunner ?? transactionRunner,
  };
}

test('formatLoan menghasilkan tanggal, durasi, dan label status', () => {
  const loan = formatLoan(loanRow());

  assert.equal(loan.tanggalMulai, '2026-12-20');
  assert.equal(loan.tanggalSelesai, '2026-12-22');
  assert.equal(loan.durasi, 3);
  assert.equal(loan.statusLabel, 'Menunggu Persetujuan');
  assert.equal(loan.isFinal, false);
  assert.equal(loan.assetNama, 'Tenda Lipat 3x3');
  assert.equal(loan.namaPemohon, 'Budi Santoso (Demo)');
});

test('formatLoan menandai ditolak dan dikembalikan sebagai final', () => {
  assert.equal(formatLoan(loanRow({ status: 'DITOLAK' })).isFinal, true);
  assert.equal(
    formatLoan(loanRow({ status: 'DIKEMBALIKAN' })).isFinal,
    true,
  );
});

test('listLoans warga hanya meminta permohonan miliknya', async () => {
  const deps = createDependencies();

  const result = await listLoans(
    { userId: OWNER_ID, role: 'WARGA' },
    deps.loanRepository,
  );

  assert.equal(deps.calls.findLoansByUser, 1);
  assert.equal(deps.calls.findAllLoans, 0);
  assert.equal(result.total, 1);
});

test('listLoans Ketua RT dan Koordinator melihat seluruh permohonan', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR']) {
    const deps = createDependencies();

    await listLoans({ userId: 'pengurus-1', role }, deps.loanRepository);

    assert.equal(deps.calls.findAllLoans, 1);
    assert.equal(deps.calls.findLoansByUser, 0);
  }
});

test('listLoans menolak permintaan tanpa userId', async () => {
  await assert.rejects(
    () => listLoans({ role: 'WARGA' }, createDependencies().loanRepository),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});

test('createLoanRequest menyimpan pengajuan warga', async () => {
  const deps = createDependencies();

  const loan = await createLoanRequest(
    {
      userId: OWNER_ID,
      role: 'WARGA',
      now: NOW,
      input: {
        assetId: ASSET_ID,
        jumlahPinjam: 2,
        tanggalMulai: '2026-12-20',
        tanggalSelesai: '2026-12-21',
      },
    },
    deps,
  );

  assert.equal(deps.calls.createLoan.userId, OWNER_ID);
  assert.equal(deps.calls.createLoan.jumlahPinjam, 2);
  assert.equal(loan.status, 'DIAJUKAN');
});

test('createLoanRequest menolak peran selain warga', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR', 'BENDAHARA']) {
    const deps = createDependencies();

    await assert.rejects(
      () => createLoanRequest(
        {
          userId: OWNER_ID,
          role,
          now: NOW,
          input: {
            assetId: ASSET_ID,
            jumlahPinjam: 1,
            tanggalMulai: '2026-12-20',
            tanggalSelesai: '2026-12-21',
          },
        },
        deps,
      ),
      (error) => {
        assert.equal(error.statusCode, 403);
        return true;
      },
    );
  }
});

test('createLoanRequest menolak aset yang tidak ada', async () => {
  const deps = createDependencies({
    assetRepository: { findAssetById: async () => null },
  });

  await assert.rejects(
    () => createLoanRequest(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        now: NOW,
        input: {
          assetId: ASSET_ID,
          jumlahPinjam: 1,
          tanggalMulai: '2026-12-20',
          tanggalSelesai: '2026-12-21',
        },
      },
      deps,
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});

test('createLoanRequest menolak tanggal mulai di masa lalu', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () => createLoanRequest(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        now: NOW,
        input: {
          assetId: ASSET_ID,
          jumlahPinjam: 1,
          tanggalMulai: '2026-12-01',
          tanggalSelesai: '2026-12-02',
        },
      },
      deps,
    ),
    (error) => {
      assert.equal(error.statusCode, 400);
      assert.match(error.message, /masa lalu/);
      return true;
    },
  );
});

test('createLoanRequest menolak jumlah melebihi stok tersedia', async () => {
  const deps = createDependencies({
    assetRepository: {
      findAssetById: async () => assetRow({ stokTersedia: 1 }),
    },
  });

  await assert.rejects(
    () => createLoanRequest(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        now: NOW,
        input: {
          assetId: ASSET_ID,
          jumlahPinjam: 2,
          tanggalMulai: '2026-12-20',
          tanggalSelesai: '2026-12-21',
        },
      },
      deps,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      assert.match(error.message, /Stok tersedia hanya 1/);
      return true;
    },
  );

  assert.equal(deps.calls.createLoan, null);
});

test('createLoanRequest menolak durasi lebih dari 3 hari', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () => createLoanRequest(
      {
        userId: OWNER_ID,
        role: 'WARGA',
        now: NOW,
        input: {
          assetId: ASSET_ID,
          jumlahPinjam: 1,
          tanggalMulai: '2026-12-20',
          tanggalSelesai: '2026-12-24',
        },
      },
      deps,
    ),
    (error) => {
      assert.equal(error.statusCode, 400);
      assert.match(error.message, /maksimal 3 hari/);
      return true;
    },
  );
});

test('updateLoanStatus menolak peran selain Ketua RT', async () => {
  for (const role of ['WARGA', 'KOORDINATOR', 'BENDAHARA']) {
    const deps = createDependencies();

    await assert.rejects(
      () => updateLoanStatus(
        { userId: 'user-1', role, loanId: LOAN_ID, status: 'DISETUJUI' },
        deps,
      ),
      (error) => {
        assert.equal(error.statusCode, 403);
        return true;
      },
    );

    assert.equal(deps.calls.transactions, 0);
  }
});

test('updateLoanStatus menyetujui dan mengurangi stok dalam transaksi', async () => {
  const deps = createDependencies();

  const loan = await updateLoanStatus(
    {
      userId: 'ketua-1',
      role: 'KETUA_RT',
      loanId: LOAN_ID,
      status: 'DISETUJUI',
    },
    deps,
  );

  assert.equal(deps.calls.transactions, 1);
  assert.equal(deps.calls.findAssetForUpdate, 1);
  assert.deepEqual(deps.calls.decrementAvailableStock, [
    { id: ASSET_ID, amount: 1 },
  ]);
  assert.equal(deps.calls.incrementAvailableStock.length, 0);
  assert.equal(loan.status, 'DISETUJUI');
});

test('updateLoanStatus menolak persetujuan bila stok berubah/tersisa kurang', async () => {
  const deps = createDependencies({
    assetRepository: {
      findAssetForUpdate: async () => assetRow({ stokTersedia: 0 }),
    },
  });

  await assert.rejects(
    () => updateLoanStatus(
      {
        userId: 'ketua-1',
        role: 'KETUA_RT',
        loanId: LOAN_ID,
        status: 'DISETUJUI',
      },
      deps,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      assert.match(error.message, /Stok tersedia hanya 0/);
      return true;
    },
  );

  assert.equal(deps.calls.decrementAvailableStock.length, 0);
  assert.equal(deps.calls.updateLoanStatus.length, 0);
});

test('updateLoanStatus menolak permohonan tanpa mengubah stok', async () => {
  const deps = createDependencies();

  const loan = await updateLoanStatus(
    {
      userId: 'ketua-1',
      role: 'KETUA_RT',
      loanId: LOAN_ID,
      status: 'DITOLAK',
    },
    deps,
  );

  assert.equal(deps.calls.findAssetForUpdate, 0);
  assert.equal(deps.calls.decrementAvailableStock.length, 0);
  assert.equal(deps.calls.incrementAvailableStock.length, 0);
  assert.equal(loan.status, 'DITOLAK');
});

test('updateLoanStatus mengembalikan stok saat status DIKEMBALIKAN', async () => {
  const deps = createDependencies({
    loanRepository: {
      findLoanForUpdate: async () => loanRow({ status: 'DISETUJUI' }),
    },
  });

  const loan = await updateLoanStatus(
    {
      userId: 'ketua-1',
      role: 'KETUA_RT',
      loanId: LOAN_ID,
      status: 'DIKEMBALIKAN',
    },
    deps,
  );

  assert.deepEqual(deps.calls.incrementAvailableStock, [
    { id: ASSET_ID, amount: 1 },
  ]);
  assert.equal(deps.calls.decrementAvailableStock.length, 0);
  assert.equal(loan.status, 'DIKEMBALIKAN');
});

test('updateLoanStatus menolak transisi langsung DIAJUKAN ke DIKEMBALIKAN', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () => updateLoanStatus(
      {
        userId: 'ketua-1',
        role: 'KETUA_RT',
        loanId: LOAN_ID,
        status: 'DIKEMBALIKAN',
      },
      deps,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );

  assert.equal(deps.calls.incrementAvailableStock.length, 0);
});

test('updateLoanStatus menolak status yang sama', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () => updateLoanStatus(
      {
        userId: 'ketua-1',
        role: 'KETUA_RT',
        loanId: LOAN_ID,
        status: 'DIAJUKAN',
      },
      deps,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      assert.match(error.message, /sudah Menunggu Persetujuan/);
      return true;
    },
  );
});

test('updateLoanStatus menolak perubahan dari status final', async () => {
  for (const status of ['DITOLAK', 'DIKEMBALIKAN']) {
    const deps = createDependencies({
      loanRepository: {
        findLoanForUpdate: async () => loanRow({ status }),
      },
    });

    await assert.rejects(
      () => updateLoanStatus(
        {
          userId: 'ketua-1',
          role: 'KETUA_RT',
          loanId: LOAN_ID,
          status: 'DISETUJUI',
        },
        deps,
      ),
      (error) => {
        assert.equal(error.statusCode, 409);
        return true;
      },
    );
  }
});

test('updateLoanStatus mengembalikan 404 bila permohonan tidak ada', async () => {
  const deps = createDependencies({
    loanRepository: { findLoanForUpdate: async () => null },
  });

  await assert.rejects(
    () => updateLoanStatus(
      {
        userId: 'ketua-1',
        role: 'KETUA_RT',
        loanId: LOAN_ID,
        status: 'DISETUJUI',
      },
      deps,
    ),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});
