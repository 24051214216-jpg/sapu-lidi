import assert from 'node:assert/strict';
import test from 'node:test';

import {
  formatCashAccount,
  formatPeriode,
  getFinanceSummary,
} from '../../../src/services/finance.service.js';

function createRepository(overrides = {}) {
  return {
    getCashSummary: async () => ({
      totalMasuk: 8250000,
      totalKeluar: 1345000,
      saldo: 6905000,
    }),
    findInvoicesByUser: async () => [
      {
        id: 'invoice-2',
        bulan: 12,
        tahun: 2026,
        totalTagihan: '150000.00',
        status: 'BELUM_BAYAR',
      },
      {
        id: 'invoice-1',
        bulan: 11,
        tahun: 2026,
        totalTagihan: '150000.00',
        status: 'LUNAS',
      },
    ],
    findPaymentsByUser: async () => [
      {
        id: 'payment-1',
        invoiceId: 'invoice-1',
        jumlah: '150000.00',
        status: 'DITERIMA',
        bulan: 11,
        tahun: 2026,
        createdAt: '2026-11-01T00:00:00.000Z',
      },
    ],
    ...overrides,
  };
}

test('formatPeriode mengubah bulan dan tahun menjadi label Indonesia', () => {
  assert.equal(formatPeriode(12, 2026), 'Desember 2026');
  assert.equal(formatPeriode('1', 2026), 'Januari 2026');
});

test('formatPeriode menolak bulan di luar 1-12 tanpa melempar error', () => {
  assert.equal(formatPeriode(0, 2026), '2026');
  assert.equal(formatPeriode(13, 2026), '2026');
  assert.equal(formatPeriode(null, 2026), '2026');
});

test('getFinanceSummary mengembalikan saldo dan tagihan aktif', async () => {
  const summary = await getFinanceSummary('user-1', createRepository());

  assert.equal(summary.kas.saldo, 6905000);
  assert.equal(summary.kas.totalMasuk, 8250000);
  assert.equal(summary.kas.totalKeluar, 1345000);
  assert.equal(summary.tagihanAktif.id, 'invoice-2');
  assert.equal(summary.tagihanAktif.periode, 'Desember 2026');
  assert.equal(summary.tagihanAktif.statusLabel, 'Belum dibayar');
  assert.equal(summary.tagihanAktif.totalTagihan, 150000);
});

test('getFinanceSummary memakai invoice lunas bila tidak ada tagihan aktif', async () => {
  const summary = await getFinanceSummary(
    'user-1',
    createRepository({
      findInvoicesByUser: async () => [
        {
          id: 'invoice-1',
          bulan: 11,
          tahun: 2026,
          totalTagihan: '150000.00',
          status: 'LUNAS',
        },
      ],
    }),
  );

  assert.equal(summary.tagihanAktif, null);
  assert.equal(summary.tagihan.length, 1);
  assert.equal(summary.tagihan[0].statusLabel, 'Lunas');
});

test('getFinanceSummary mengembalikan tagihanAktif null tanpa tagihan', async () => {
  const summary = await getFinanceSummary(
    'user-1',
    createRepository({
      findInvoicesByUser: async () => [],
      findPaymentsByUser: async () => [],
    }),
  );

  assert.equal(summary.tagihanAktif, null);
  assert.deepEqual(summary.tagihan, []);
  assert.deepEqual(summary.pembayaran, []);
});

test('getFinanceSummary memformat riwayat pembayaran', async () => {
  const summary = await getFinanceSummary('user-1', createRepository());

  assert.equal(summary.pembayaran.length, 1);
  assert.equal(summary.pembayaran[0].periode, 'November 2026');
  assert.equal(summary.pembayaran[0].statusLabel, 'Diterima');
  assert.equal(summary.pembayaran[0].jumlah, 150000);
});

test('formatCashAccount memetakan akun demo yang lengkap', () => {
  assert.deepEqual(
    formatCashAccount({
      bankName: ' Bank Demo Nusantara ',
      accountNumber: ' 8000-0001 ',
      accountName: ' Kas RT 05 / RW 08 (Demo) ',
      isDemo: true,
    }),
    {
      bankName: 'Bank Demo Nusantara',
      accountNumber: '8000-0001',
      accountName: 'Kas RT 05 / RW 08 (Demo)',
      isDemo: true,
      available: true,
    },
  );
});

test('formatCashAccount tidak tersedia bila konfigurasi tidak lengkap', () => {
  assert.deepEqual(
    formatCashAccount({
      bankName: 'Bank Demo Nusantara',
      accountNumber: '',
      accountName: 'Kas RT',
      isDemo: true,
    }),
    {
      bankName: null,
      accountNumber: null,
      accountName: null,
      isDemo: false,
      available: false,
    },
  );
});

test('getFinanceSummary menyertakan rekeningKas dari konfigurasi', async () => {
  const summary = await getFinanceSummary(
    'user-1',
    createRepository(),
    {
      bankName: 'Bank Demo Nusantara',
      accountNumber: '8000-0001',
      accountName: 'Kas RT 05 / RW 08 (Demo)',
      isDemo: true,
    },
  );

  assert.equal(summary.rekeningKas.available, true);
  assert.equal(summary.rekeningKas.bankName, 'Bank Demo Nusantara');
  assert.equal(summary.rekeningKas.accountNumber, '8000-0001');
  assert.equal(summary.rekeningKas.isDemo, true);
});

test('getFinanceSummary menolak permintaan tanpa userId', async () => {
  await assert.rejects(
    () => getFinanceSummary(null, createRepository()),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});
