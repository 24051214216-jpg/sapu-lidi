import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createLoanSchema,
  firstValidationMessage,
  loanIdSchema,
  loanListQuerySchema,
  updateLoanStatusSchema,
} from '../../../src/validators/loan.validator.js';

function validLoan(overrides = {}) {
  return {
    assetId: '81111111-1111-4111-8111-111111111101',
    jumlahPinjam: 1,
    tanggalMulai: '2026-12-20',
    tanggalSelesai: '2026-12-22',
    ...overrides,
  };
}

test('createLoanSchema menerima pengajuan valid', () => {
  const result = createLoanSchema.safeParse(validLoan());

  assert.equal(result.success, true);
  assert.equal(result.data.jumlahPinjam, 1);
});

test('createLoanSchema menolak ID aset yang bukan UUID', () => {
  const result = createLoanSchema.safeParse(
    validLoan({ assetId: 'INV-001' }),
  );

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /ID tidak valid/);
});

test('createLoanSchema menolak jumlah pinjam nol atau negatif', () => {
  for (const jumlahPinjam of [0, -1]) {
    const result = createLoanSchema.safeParse(validLoan({ jumlahPinjam }));

    assert.equal(result.success, false);
    assert.match(firstValidationMessage(result.error), /minimal 1/);
  }
});

test('createLoanSchema menolak jumlah pinjam pecahan', () => {
  const result = createLoanSchema.safeParse(validLoan({ jumlahPinjam: 1.5 }));

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /bilangan bulat/);
});

test('createLoanSchema menolak format tanggal yang salah', () => {
  for (const tanggalMulai of ['20-12-2026', '2026-02-31', 'besok']) {
    const result = createLoanSchema.safeParse(
      validLoan({ tanggalMulai }),
    );

    assert.equal(result.success, false);
    assert.match(firstValidationMessage(result.error), /Format tanggal/);
  }
});

test('createLoanSchema menolak tanggal selesai sebelum tanggal mulai', () => {
  const result = createLoanSchema.safeParse(
    validLoan({
      tanggalMulai: '2026-12-22',
      tanggalSelesai: '2026-12-20',
    }),
  );

  assert.equal(result.success, false);
  assert.match(
    firstValidationMessage(result.error),
    /tidak boleh sebelum/,
  );
});

test('createLoanSchema menolak durasi lebih dari 3 hari', () => {
  const result = createLoanSchema.safeParse(
    validLoan({
      tanggalMulai: '2026-12-20',
      tanggalSelesai: '2026-12-24',
    }),
  );

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /maksimal 3 hari/);
});

test('createLoanSchema menerima durasi tepat 3 hari', () => {
  assert.equal(
    createLoanSchema.safeParse(
      validLoan({
        tanggalMulai: '2026-12-20',
        tanggalSelesai: '2026-12-22',
      }),
    ).success,
    true,
  );
});

test('updateLoanStatusSchema hanya menerima empat status yang didokumentasikan', () => {
  for (const status of [
    'DIAJUKAN',
    'DISETUJUI',
    'DITOLAK',
    'DIKEMBALIKAN',
  ]) {
    assert.equal(updateLoanStatusSchema.safeParse({ status }).success, true);
  }

  assert.equal(
    updateLoanStatusSchema.safeParse({ status: 'DIPINJAM' }).success,
    false,
  );
});

test('loanListQuerySchema menerima status dan limit berupa string', () => {
  const result = loanListQuerySchema.safeParse({
    status: 'DIAJUKAN',
    limit: '10',
  });

  assert.equal(result.success, true);
  assert.equal(result.data.limit, 10);
});

test('loanListQuerySchema menolak status asing', () => {
  assert.equal(
    loanListQuerySchema.safeParse({ status: 'BATAL' }).success,
    false,
  );
});

test('loanIdSchema menolak ID yang bukan UUID', () => {
  assert.equal(loanIdSchema.safeParse('LOAN-1').success, false);
  assert.equal(
    loanIdSchema.safeParse('82111111-1111-4111-8111-111111111101').success,
    true,
  );
});

test('firstValidationMessage memberi pesan cadangan', () => {
  assert.equal(firstValidationMessage(null), 'Data yang dikirim tidak valid.');
});
