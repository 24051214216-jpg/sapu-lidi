import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createEmergencySchema,
  firstValidationMessage,
  sosIdSchema,
  sosListQuerySchema,
  updateEmergencyStatusSchema,
} from '../../../src/validators/emergency.validator.js';

function validSos(overrides = {}) {
  return {
    kategori: 'Pos Ronda',
    latitude: -7.335,
    longitude: 112.74,
    ...overrides,
  };
}

test('createEmergencySchema menerima laporan valid', () => {
  const result = createEmergencySchema.safeParse(validSos());

  assert.equal(result.success, true);
  assert.equal(result.data.kategori, 'Pos Ronda');
});

test('createEmergencySchema menerima semua kategori SOS', () => {
  for (const kategori of [
    'Pos Ronda',
    'Damkar & Warga',
    'Ambulans RW',
    'Tim Reaksi Bencana',
  ]) {
    assert.equal(createEmergencySchema.safeParse(validSos({ kategori })).success, true, kategori);
  }
});

test('createEmergencySchema menolak kategori asing', () => {
  const result = createEmergencySchema.safeParse(validSos({ kategori: 'Polisi' }));

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /Kategori laporan tidak dikenali/);
});

test('createEmergencySchema menolak latitude di luar rentang', () => {
  for (const latitude of [-91, 91, 'tidak-angka', null, undefined]) {
    const result = createEmergencySchema.safeParse(validSos({ latitude }));

    assert.equal(result.success, false, String(latitude));
    assert.match(firstValidationMessage(result.error), /latitude tidak valid/);
  }
});

test('createEmergencySchema menolak longitude di luar rentang', () => {
  for (const longitude of [-181, 181, NaN, Infinity]) {
    const result = createEmergencySchema.safeParse(validSos({ longitude }));

    assert.equal(result.success, false, String(longitude));
    assert.match(firstValidationMessage(result.error), /longitude tidak valid/);
  }
});

test('createEmergencySchema menolak koordinat bukan angka (string angka ditolak)', () => {
  const result = createEmergencySchema.safeParse(validSos({ latitude: '-7.335' }));

  assert.equal(result.success, false);
});

test('updateEmergencyStatusSchema hanya menerima status SOS yang terdokumentasi', () => {
  for (const status of ['MENUNGGU', 'DIPROSES', 'SELESAI']) {
    assert.equal(updateEmergencyStatusSchema.safeParse({ status }).success, true, status);
  }

  for (const status of ['PENDING', 'DITOLAK', 'DIAJUKAN', '']) {
    assert.equal(updateEmergencyStatusSchema.safeParse({ status }).success, false, status);
  }
});

test('sosListQuerySchema menerima status dan limit berupa string', () => {
  const result = sosListQuerySchema.safeParse({ status: 'MENUNGGU', limit: '20' });

  assert.equal(result.success, true);
  assert.equal(result.data.limit, 20);
});

test('sosListQuerySchema menolak status asing', () => {
  const result = sosListQuerySchema.safeParse({ status: 'PENDING' });

  assert.equal(result.success, false);
});

test('sosIdSchema menolak ID yang bukan UUID', () => {
  assert.equal(sosIdSchema.safeParse('bukan-uuid').success, false);
  assert.equal(
    sosIdSchema.safeParse('91111111-1111-4111-8111-111111111901').success,
    true,
  );
});

test('firstValidationMessage memberi pesan cadangan', () => {
  assert.equal(firstValidationMessage(null), 'Data yang dikirim tidak valid.');
});
