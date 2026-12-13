import assert from 'node:assert/strict';
import test from 'node:test';

import {
  aspirationIdSchema,
  aspirationListQuerySchema,
  createAspirationCommentSchema,
  createAspirationSchema,
  firstValidationMessage,
  updateAspirationSchema,
  updateAspirationStatusSchema,
} from '../../../src/validators/aspiration.validator.js';

function validAspiration(overrides = {}) {
  return {
    judul: 'Penambahan Titik Lampu Jalan LED',
    isi: 'Gang 3 cukup gelap saat malam hari dan rawan bagi warga yang pulang malam.',
    kategori: 'Fasilitas Umum',
    ...overrides,
  };
}

test('createAspirationSchema menerima usulan valid', () => {
  const result = createAspirationSchema.safeParse(validAspiration());

  assert.equal(result.success, true);
  assert.equal(result.data.kategori, 'Fasilitas Umum');
});

test('createAspirationSchema menerima semua kategori kanonis', () => {
  for (const kategori of ['Fasilitas Umum', 'Kebersihan', 'Keamanan', 'Sosial']) {
    assert.equal(
      createAspirationSchema.safeParse(validAspiration({ kategori })).success,
      true,
      kategori,
    );
  }
});

test('createAspirationSchema menolak kategori asing dan teks terlalu pendek', () => {
  assert.equal(
    createAspirationSchema.safeParse(validAspiration({ kategori: 'Politik' }))
      .success,
    false,
  );
  assert.equal(
    createAspirationSchema.safeParse(validAspiration({ judul: 'Hai' })).success,
    false,
  );
  assert.equal(
    createAspirationSchema.safeParse(validAspiration({ isi: 'pendek' })).success,
    false,
  );
});

test('createAspirationSchema mengubah gambar kosong menjadi null', () => {
  const result = createAspirationSchema.safeParse(
    validAspiration({ gambarUrl: '', gambarCaption: '  ' }),
  );

  assert.equal(result.success, true);
  assert.equal(result.data.gambarUrl, null);
  assert.equal(result.data.gambarCaption, null);
});

test('updateAspirationSchema menolak perubahan kosong', () => {
  assert.equal(updateAspirationSchema.safeParse({}).success, false);
  assert.equal(
    updateAspirationSchema.safeParse({ isi: 'Isi usulan yang diperbarui warga.' })
      .success,
    true,
  );
});

test('createAspirationCommentSchema menolak komentar kosong', () => {
  assert.equal(
    createAspirationCommentSchema.safeParse({ isi: '   ' }).success,
    false,
  );
  assert.equal(
    createAspirationCommentSchema.safeParse({ isi: 'Setuju dengan usulan ini.' })
      .success,
    true,
  );
});

test('updateAspirationStatusSchema hanya menerima status aspirasi', () => {
  for (const status of ['DIAJUKAN', 'DIPROSES', 'SELESAI', 'DITOLAK']) {
    assert.equal(
      updateAspirationStatusSchema.safeParse({ status }).success,
      true,
      status,
    );
  }
  assert.equal(
    updateAspirationStatusSchema.safeParse({ status: 'TERBIT' }).success,
    false,
  );
});

test('aspirationListQuerySchema menerima filter dan mengubah tipe', () => {
  const result = aspirationListQuerySchema.safeParse({
    kategori: 'Keamanan',
    status: 'DIAJUKAN',
    q: '  portal ',
    mineOnly: 'true',
    limit: '25',
    offset: '50',
  });

  assert.equal(result.success, true);
  assert.equal(result.data.q, 'portal');
  assert.equal(result.data.mineOnly, true);
  assert.equal(result.data.limit, 25);
  assert.equal(result.data.offset, 50);
});

test('aspirationListQuerySchema menolak nilai di luar rentang', () => {
  assert.equal(
    aspirationListQuerySchema.safeParse({ status: 'TERBIT' }).success,
    false,
  );
  assert.equal(
    aspirationListQuerySchema.safeParse({ limit: '101' }).success,
    false,
  );
  assert.equal(
    aspirationListQuerySchema.safeParse({ offset: '-1' }).success,
    false,
  );
});

test('aspirationIdSchema memvalidasi UUID', () => {
  assert.equal(
    aspirationIdSchema.safeParse('91111111-1111-4111-8111-111111111101').success,
    true,
  );
  assert.equal(aspirationIdSchema.safeParse('bukan-uuid').success, false);
});

test('firstValidationMessage memberi pesan cadangan', () => {
  assert.equal(firstValidationMessage(null), 'Data yang dikirim tidak valid.');
});
