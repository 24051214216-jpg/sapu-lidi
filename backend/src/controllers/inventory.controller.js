import { getAsset, listAssets } from '../services/inventory.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  assetIdSchema,
  firstValidationMessage,
  inventoryAssetQuerySchema,
} from '../validators/inventory.validator.js';

function sendServiceError(res, error) {
  const statusCode = Number.isInteger(error.statusCode)
    ? error.statusCode
    : 500;

  if (statusCode >= 500) {
    console.error(error);
  }

  return res.status(statusCode).json({
    success: false,
    message: statusCode >= 500
      ? 'Terjadi kesalahan pada server.'
      : error.message,
  });
}

/**
 * GET /api/v1/inventory/assets
 * Katalog aset aktif. Stok tersedia berasal dari kolom Asset.stokTersedia.
 */
export async function assets(req, res) {
  const query = inventoryAssetQuerySchema.safeParse(req.query);

  if (!query.success) {
    return res.status(400).json({
      success: false,
      message: firstValidationMessage(query.error),
    });
  }

  try {
    const data = await listAssets({
      kategori: query.data.kategori ?? null,
      limit: query.data.limit ?? 100,
    });

    return successResponse(res, {
      message: 'Katalog inventaris berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendServiceError(res, error);
  }
}

/**
 * GET /api/v1/inventory/assets/:id
 * Detail satu aset aktif.
 */
export async function assetDetail(req, res) {
  const parsed = assetIdSchema.safeParse(req.params.id);

  if (!parsed.success) {
    return res.status(400).json({
      success: false,
      message: firstValidationMessage(parsed.error),
    });
  }

  try {
    const data = await getAsset(parsed.data);

    return successResponse(res, {
      message: 'Detail inventaris berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendServiceError(res, error);
  }
}
