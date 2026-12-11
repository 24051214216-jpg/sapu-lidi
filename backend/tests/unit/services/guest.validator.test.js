import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createGuestSchema,
  firstValidationMessage,
  guestIdSchema,
  guestListQuerySchema,
} from '../../../src/validators/guest.validator.js';

function validGuest(overrides = {}) {
  return {
    namaTamu: 'Siti Rahmawati',
    nikTamu: '3174012345670001',
    hubungan: 'Keluarga / Kerabat Kandung',
    tglMulai: '2026-12-10',
    tglSelesai: '2026-12-12',
    ...overrides,
  };
}

test('createGuestSchema menerima data tamu yang valid', () => {
  const result = createGuestSchema.safeParse(validGuest());

  assert.equal(result.success, true);
  assert.equal(result.data.namaTamu, 'Siti Rahmawati');
});

test('createGuestSchema menolak NIK yang bukan 16 digit', () => {
  const result = createGuestSchema.safeParse(validGuest({ nikTamu: '12345' }));

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /16 digit/);
});

test('createGuestSchema menolak tanggal selesai sebelum tanggal mulai', () => {
  const result = createGuestSchema.safeParse(
    validGuest({ tglMulai: '2026-12-12', tglSelesai: '2026-12-10' }),
  );

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /setelah tanggal mulai/);
});

test('createGuestSchema menolak tanggal selesai yang sama dengan tanggal mulai', () => {
  const result = createGuestSchema.safeParse(
    validGuest({ tglMulai: '2026-12-12', tglSelesai: '2026-12-12' }),
  );

  assert.equal(result.success, false);
});

test('createGuestSchema menolak format tanggal yang salah', () => {
  const result = createGuestSchema.safeParse(
    validGuest({ tglMulai: '12-12-2026' }),
  );

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /YYYY-MM-DD/);
});

test('createGuestSchema menolak hubungan di luar pilihan form', () => {
  const result = createGuestSchema.safeParse(
    validGuest({ hubungan: 'Tamu Tidak Dikenal' }),
  );

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /tidak dikenali/);
});

test('guestListQuerySchema menerima status dan limit', () => {
  const result = guestListQuerySchema.safeParse({
    status: 'MENGINAP',
    limit: '10',
  });

  assert.equal(result.success, true);
  assert.equal(result.data.limit, 10);
});

test('guestListQuerySchema menolak status di luar MENGINAP/SELESAI', () => {
  assert.equal(
    guestListQuerySchema.safeParse({ status: 'BATAL' }).success,
    false,
  );
});

test('guestIdSchema menolak ID yang bukan UUID', () => {
  assert.equal(guestIdSchema.safeParse('guest-1').success, false);
  assert.equal(
    guestIdSchema.safeParse('a1111111-1111-4111-8111-111111111101').success,
    true,
  );
});

test('firstValidationMessage memberi pesan cadangan', () => {
  assert.equal(firstValidationMessage(null), 'Data yang dikirim tidak valid.');
});
