import { getFinanceSummary } from '../services/finance.service.js';
import { successResponse } from '../utils/api_response.js';

function sendError(res, error) {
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
 * GET /api/v1/finance/summary
 * Ringkasan kas lingkungan, tagihan aktif, dan riwayat pembayaran warga.
 */
export async function summary(req, res) {
  try {
    const data = await getFinanceSummary(req.user?.id);

    return successResponse(res, {
      message: 'Ringkasan keuangan berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}
