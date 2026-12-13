import assert from 'node:assert/strict';
import test from 'node:test';

import {
  listPendingPayments,
  submitPayment,
  verifyPayment,
} from '../../../src/services/payment.service.js';

const OWNER_ID = '11111111-1111-4111-8111-111111111111';
const OTHER_ID = '11111111-1111-4111-8111-111111111191';
const KETUA_ID = '11111111-1111-4111-8111-111111111112';
const INVOICE_ID = '31111111-1111-4111-8111-111111111103';
const PAYMENT_ID = '41111111-1111-4111-8111-111111111101';

function invoiceRow(overrides = {}) {
  return {
    id: INVOICE_ID,
    userId: OWNER_ID,
    bulan: 12,
    tahun: 2026,
    totalTagihan: 150000,
    status: 'BELUM_BAYAR',
    ...overrides,
  };
}

function paymentRow(overrides = {}) {
  return {
    id: PAYMENT_ID,
    invoiceId: INVOICE_ID,
    userId: OWNER_ID,
    jumlah: 150000,
    status: 'PENDING',
    buktiTransfer: 'bukti-tes.jpg',
    bulan: 12,
    tahun: 2026,
    totalTagihan: 150000,
    invoiceStatus: 'MENUNGGU_VERIFIKASI',
    namaPembayar: 'Budi Santoso (Demo)',
    blokRumah: 'A',
    noRumah: '1',
    createdAt: new Date('2026-12-12T08:00:00Z'),
    ...overrides,
  };
}

function createDependencies({ invoice = invoiceRow(), payment = paymentRow() } = {}) {
  const calls = {
    created: null,
    invoiceStatus: [],
    cashEntries: [],
    paymentStatus: [],
  };

  const payments = {
    async createPayment(data) {
      calls.created = data;
      return paymentRow({
        invoiceId: data.invoiceId,
        userId: data.userId,
        jumlah: data.jumlah,
        buktiTransfer: data.buktiTransfer,
      });
    },
    async findPaymentByIdForUpdate() {
      return payment;
    },
    async findPendingPayments() {
      return [payment];
    },
    async updatePaymentStatus(id, status) {
      calls.paymentStatus.push([id, status]);
      return paymentRow({ status });
    },
  };

  const finance = {
    async findInvoiceByIdForUpdate() {
      return invoice;
    },
    async updateInvoiceStatus(id, status) {
      calls.invoiceStatus.push([id, status]);
      return true;
    },
    async insertCashEntry(data) {
      calls.cashEntries.push(data);
      return 'cash-id';
    },
  };

  return {
    calls,
    payments,
    finance,
    transactionRunner: async (callback) => callback({}),
  };
}

function submitArgs(overrides = {}) {
  return {
    userId: OWNER_ID,
    role: 'WARGA',
    invoiceId: INVOICE_ID,
    jumlah: 150000,
    buktiFilename: 'bukti-tes.jpg',
    ...overrides,
  };
}

test('warga dapat mengajukan pembayaran lunas untuk tagihannya', async () => {
  const deps = createDependencies();

  const payment = await submitPayment(submitArgs(), deps);

  assert.equal(payment.status, 'PENDING');
  assert.equal(payment.hasBukti, true);
  assert.equal(deps.calls.created.jumlah, 150000);
  assert.deepEqual(deps.calls.invoiceStatus, [
    [INVOICE_ID, 'MENUNGGU_VERIFIKASI'],
  ]);
});

test('pengajuan ditolak bila jumlah tidak sama dengan total tagihan', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () => submitPayment(submitArgs({ jumlah: 100000 }), deps),
    (error) => error.statusCode === 400,
  );
});

test('pengajuan ditolak bila tagihan bukan milik pengaju', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () => submitPayment(submitArgs({ userId: OTHER_ID }), deps),
    (error) => error.statusCode === 403,
  );
});

test('pengajuan ditolak bila tagihan sudah menunggu verifikasi', async () => {
  const deps = createDependencies({
    invoice: invoiceRow({ status: 'MENUNGGU_VERIFIKASI' }),
  });

  await assert.rejects(
    () => submitPayment(submitArgs(), deps),
    (error) => error.statusCode === 409,
  );
});

test('pengajuan ditolak untuk peran pengurus', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () => submitPayment(submitArgs({ role: 'KETUA_RT' }), deps),
    (error) => error.statusCode === 403,
  );
});

test('pengurus menerima pembayaran: tagihan lunas dan kas bertambah', async () => {
  const deps = createDependencies();

  const payment = await verifyPayment(
    {
      userId: KETUA_ID,
      role: 'KETUA_RT',
      paymentId: PAYMENT_ID,
      status: 'DITERIMA',
    },
    deps,
  );

  assert.equal(payment.status, 'DITERIMA');
  assert.deepEqual(deps.calls.paymentStatus, [[PAYMENT_ID, 'DITERIMA']]);
  assert.deepEqual(deps.calls.invoiceStatus, [[INVOICE_ID, 'LUNAS']]);
  assert.equal(deps.calls.cashEntries.length, 1);
  assert.equal(deps.calls.cashEntries[0].tipe, 'MASUK');
  assert.equal(deps.calls.cashEntries[0].jumlah, 150000);
  assert.match(deps.calls.cashEntries[0].keterangan, /Desember 2026/);
});

test('pengurus menolak pembayaran: tagihan kembali belum dibayar', async () => {
  const deps = createDependencies({
    invoice: invoiceRow({ status: 'MENUNGGU_VERIFIKASI' }),
  });

  const payment = await verifyPayment(
    {
      userId: KETUA_ID,
      role: 'KOORDINATOR',
      paymentId: PAYMENT_ID,
      status: 'DITOLAK',
    },
    deps,
  );

  assert.equal(payment.status, 'DITOLAK');
  assert.deepEqual(deps.calls.invoiceStatus, [[INVOICE_ID, 'BELUM_BAYAR']]);
  assert.equal(deps.calls.cashEntries.length, 0);
});

test('verifikasi ditolak untuk warga biasa', async () => {
  const deps = createDependencies();

  await assert.rejects(
    () =>
      verifyPayment(
        {
          userId: OWNER_ID,
          role: 'WARGA',
          paymentId: PAYMENT_ID,
          status: 'DITERIMA',
        },
        deps,
      ),
    (error) => error.statusCode === 403,
  );
});

test('antrean verifikasi hanya untuk pengurus', async () => {
  const deps = createDependencies();

  const data = await listPendingPayments(
    { role: 'KETUA_RT' },
    deps.payments,
  );

  assert.equal(data.total, 1);
  assert.equal(data.payments[0].namaPembayar, 'Budi Santoso (Demo)');

  await assert.rejects(
    () => listPendingPayments({ role: 'WARGA' }, deps.payments),
    (error) => error.statusCode === 403,
  );
});
