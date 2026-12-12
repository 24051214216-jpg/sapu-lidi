import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createNewsSchema,
  firstValidationMessage,
  newsIdSchema,
  newsListQuerySchema,
  updateNewsSchema,
  updateNewsStatusSchema,
} from '../../../src/validators/news.validator.js';

function validNews(overrides = {}) {
  return {
    judul: 'Kerja Bakti Minggu Ini',
    konten: 'Kerja bakti membersihkan selokan bersama warga mulai pukul 07.00 WIB.',
    kategori: 'Kerja Bakti',
    ...overrides,
  };
}

test('createNewsSchema menerima berita valid', () => {
  const result = createNewsSchema.safeParse(validNews());

  assert.equal(result.success, true);
  assert.equal(result.data.kategori, 'Kerja Bakti');
});

test('createNewsSchema menerima semua kategori kanonis', () => {
  for (const kategori of [
    'Pengumuman',
    'Keamanan',
    'Lingkungan',
    'Kerja Bakti',
    'Kabar Duka',
    'Syukuran & Hajatan',
    'Barang Hilang / Ditemukan',
    'Kabar Umum',
  ]) {
    assert.equal(
      createNewsSchema.safeParse(validNews({ kategori })).success,
      true,
      kategori,
    );
  }
});

test('createNewsSchema menolak kategori asing', () => {
  const result = createNewsSchema.safeParse(validNews({ kategori: 'Politik' }));

  assert.equal(result.success, false);
  assert.match(firstValidationMessage(result.error), /tidak dikenali/);
});

test('createNewsSchema menolak judul dan konten terlalu pendek', () => {
  assert.equal(
    createNewsSchema.safeParse(validNews({ judul: 'Hai' })).success,
    false,
  );
  assert.equal(
    createNewsSchema.safeParse(validNews({ konten: 'pendek' })).success,
    false,
  );
});

test('createNewsSchema mengubah gambarUrl kosong menjadi null', () => {
  const result = createNewsSchema.safeParse(validNews({ gambarUrl: '' }));

  assert.equal(result.success, true);
  assert.equal(result.data.gambarUrl, null);
});

test('updateNewsSchema menolak body kosong tanpa perubahan', () => {
  assert.equal(updateNewsSchema.safeParse({}).success, false);
  assert.equal(
    updateNewsSchema.safeParse({ judul: 'Judul Baru Kabar Warga' }).success,
    true,
  );
});

test('updateNewsStatusSchema hanya menerima status publikasi', () => {
  for (const status of ['MENUNGGU', 'TERBIT', 'DITOLAK']) {
    assert.equal(updateNewsStatusSchema.safeParse({ status }).success, true, status);
  }
  assert.equal(updateNewsStatusSchema.safeParse({ status: 'DRAFT' }).success, false);
});

test('newsListQuerySchema menerima kategori, cakupan, q, dan limit', () => {
  const result = newsListQuerySchema.safeParse({
    kategori: 'Keamanan',
    cakupan: 'internal',
    q: '  portal  ',
    limit: '10',
  });

  assert.equal(result.success, true);
  assert.equal(result.data.q, 'portal');
  assert.equal(result.data.limit, 10);
});

test('newsListQuerySchema menolak cakupan asing dan limit di luar rentang', () => {
  assert.equal(
    newsListQuerySchema.safeParse({ cakupan: 'semua' }).success,
    false,
  );
  assert.equal(newsListQuerySchema.safeParse({ limit: '0' }).success, false);
  assert.equal(newsListQuerySchema.safeParse({ limit: '101' }).success, false);
});

test('newsIdSchema memvalidasi UUID', () => {
  assert.equal(
    newsIdSchema.safeParse('61111111-1111-4111-8111-111111111101').success,
    true,
  );
  assert.equal(newsIdSchema.safeParse('bukan-uuid').success, false);
});

test('firstValidationMessage memberi pesan cadangan', () => {
  assert.equal(firstValidationMessage(null), 'Data yang dikirim tidak valid.');
});
