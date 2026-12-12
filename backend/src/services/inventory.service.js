import { AppError } from '../utils/app_error.js';
import * as inventoryRepository from '../repositories/inventory_item.repository.js';

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);
  return Number.isNaN(date.getTime()) ? null : date.toISOString();
}

export function formatAsset(row) {
  const total = Number(row.stokTotal ?? 0);
  const available = Number(row.stokTersedia ?? 0);
  const borrowed = total - available;

  return {
    id: row.id,
    namaAset: row.namaAset,
    kategori: row.kategori,
    kondisi: row.kondisi,
    stokTotal: total,
    stokTersedia: available,
    stokDipinjam: borrowed > 0 ? borrowed : 0,
    isAvailable: available > 0,
    createdAt: isoOrNull(row.createdAt),
    updatedAt: isoOrNull(row.updatedAt),
  };
}

/** Katalog aset aktif beserta stok yang benar-benar tersedia. */
export async function listAssets(
  { kategori = null, limit = 100 },
  repository = inventoryRepository,
) {
  const rows = await repository.findAllAssets({ kategori, limit });
  const assets = rows.map(formatAsset);

  return { assets, total: assets.length };
}

/** Detail satu aset untuk kebutuhan tampilan/verifikasi. */
export async function getAsset(
  assetId,
  repository = inventoryRepository,
) {
  const row = await repository.findAssetById(assetId);

  if (!row) {
    throw new AppError('Aset tidak ditemukan.', 404);
  }

  return formatAsset(row);
}
