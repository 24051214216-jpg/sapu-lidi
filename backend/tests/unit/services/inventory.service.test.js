import assert from 'node:assert/strict';
import test from 'node:test';

import {
  formatAsset,
  getAsset,
  listAssets,
} from '../../../src/services/inventory.service.js';

function assetRow(overrides = {}) {
  return {
    id: '81111111-1111-4111-8111-111111111101',
    namaAset: 'Tenda Lipat 3x3',
    kategori: 'Perlengkapan Acara',
    kondisi: 'BAIK',
    stokTotal: 6,
    stokTersedia: 5,
    createdAt: new Date('2026-12-01T08:00:00Z'),
    updatedAt: new Date('2026-12-10T08:00:00Z'),
    ...overrides,
  };
}

test('formatAsset menghitung stok dipinjam dan ketersediaan', () => {
  const asset = formatAsset(assetRow());

  assert.equal(asset.namaAset, 'Tenda Lipat 3x3');
  assert.equal(asset.stokTotal, 6);
  assert.equal(asset.stokTersedia, 5);
  assert.equal(asset.stokDipinjam, 1);
  assert.equal(asset.isAvailable, true);
});

test('formatAsset menandai stok habis dan tidak pernah negatif', () => {
  const asset = formatAsset(assetRow({ stokTotal: 2, stokTersedia: 0 }));

  assert.equal(asset.isAvailable, false);
  assert.equal(asset.stokDipinjam, 2);
});

test('listAssets mengembalikan katalog beserta total', async () => {
  const result = await listAssets(
    { limit: 100 },
    { findAllAssets: async () => [assetRow(), assetRow({ id: 'asset-2' })] },
  );

  assert.equal(result.total, 2);
  assert.equal(result.assets.length, 2);
});

test('listAssets meneruskan filter kategori dan limit', async () => {
  let received = null;

  await listAssets(
    { kategori: 'Elektronik', limit: 10 },
    {
      findAllAssets: async (options) => {
        received = options;
        return [];
      },
    },
  );

  assert.deepEqual(received, { kategori: 'Elektronik', limit: 10 });
});

test('getAsset mengembalikan detail aset', async () => {
  const asset = await getAsset(
    '81111111-1111-4111-8111-111111111101',
    { findAssetById: async () => assetRow() },
  );

  assert.equal(asset.id, '81111111-1111-4111-8111-111111111101');
});

test('getAsset mengembalikan 404 bila aset tidak ada', async () => {
  await assert.rejects(
    () => getAsset('asset-1', { findAssetById: async () => null }),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});
