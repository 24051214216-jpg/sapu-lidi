import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createLetterSchema,
  firstValidationMessage,
  letterIdSchema,
  letterListQuerySchema,
  updateLetterStatusSchema,
} from '../../../src/validators/letter.validator.js';

function validLetter(overrides = {}) {
  return {
    jenisSurat: 'Surat Pengantar RT',
    keperluan: 'Untuk persyaratan administrasi sekolah anak.',
    ...overrides,
  };
}

test('createLetterSchema menerima jenis surat dan keperluan valid', () => {
  const result = createLetterSchema.safeParse(validLetter());

  assert.equal(result.success, true);
  assert.equal(result.data.jenisSurat, 'Surat Pengantar RT');
});

test('createLetterSchema menolak jenis surat di luar katalog', () => {
  const result = createLetterSchema.safeParse(
    validLetter({ jenisSurat: 'Surat Keterangan Kaya' }),
  );

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /tidak dikenali/);
});

test('createLetterSchema menolak keperluan kurang dari 10 karakter', () => {
  const result = createLetterSchema.safeParse(
    validLetter({ keperluan: 'Sekolah' }),
  );

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /minimal 10/);
});

test('createLetterSchema merapikan spasi pada keperluan', () => {
  const result = createLetterSchema.safeParse(
    validLetter({ keperluan: '   Untuk administrasi sekolah anak.   ' }),
  );

  assert.equal(result.success, true);
  assert.equal(result.data.keperluan, 'Untuk administrasi sekolah anak.');
});

test('updateLetterStatusSchema menerima status yang dikenal', () => {
  for (const status of ['PENDING', 'DIPROSES', 'SELESAI', 'DITOLAK']) {
    assert.equal(updateLetterStatusSchema.safeParse({ status }).success, true);
  }
});

test('updateLetterStatusSchema menolak status asing', () => {
  assert.equal(
    updateLetterStatusSchema.safeParse({ status: 'DISETUJUI' }).success,
    false,
  );
});

test('letterListQuerySchema menerima status dan limit berupa string', () => {
  const result = letterListQuerySchema.safeParse({
    status: 'PENDING',
    limit: '10',
  });

  assert.equal(result.success, true);
  assert.equal(result.data.limit, 10);
});

test('letterListQuerySchema menolak status di luar daftar', () => {
  assert.equal(
    letterListQuerySchema.safeParse({ status: 'BATAL' }).success,
    false,
  );
});

test('letterIdSchema menolak ID yang bukan UUID', () => {
  assert.equal(letterIdSchema.safeParse('ES-123').success, false);
  assert.equal(
    letterIdSchema.safeParse('91111111-1111-4111-8111-111111111101').success,
    true,
  );
});

test('firstValidationMessage memberi pesan cadangan', () => {
  assert.equal(firstValidationMessage(null), 'Data yang dikirim tidak valid.');
});
