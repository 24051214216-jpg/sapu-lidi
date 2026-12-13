import {
  createContribution,
  getMyRewards,
  listPendingContributions,
  listPublicSummaries,
  verifyContribution,
} from '../services/reward.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  contributionIdSchema,
  createContributionSchema,
  firstValidationMessage,
  rewardListQuerySchema,
  verifyContributionSchema,
} from '../validators/reward.validator.js';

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

function parseOrFail(schema, value) {
  const result = schema.safeParse(value);

  if (!result.success) {
    return { error: firstValidationMessage(result.error) };
  }

  return { data: result.data };
}

/**
 * GET /api/v1/rewards/me
 * Ringkasan, riwayat kontribusi, dan ledger milik pengguna yang login.
 */
export async function mySummary(req, res) {
  try {
    const data = await getMyRewards({
      userId: req.user?.id,
      role: req.user?.role,
    });

    return successResponse(res, {
      message: 'Ringkasan Rewards berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/rewards/public
 * Ringkasan publik warga: nama, total poin, badge, dan kegiatan terverifikasi.
 */
export async function publicSummaries(req, res) {
  const query = parseOrFail(rewardListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listPublicSummaries({
      userId: req.user?.id,
      role: req.user?.role,
      limit: query.data?.limit ?? 100,
    });

    return successResponse(res, {
      message: 'Ringkasan Rewards warga berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/rewards/pending
 * Antrean verifikasi khusus Ketua RT pada MVP.
 */
export async function pending(req, res) {
  try {
    const data = await listPendingContributions({
      userId: req.user?.id,
      role: req.user?.role,
    });

    return successResponse(res, {
      message: 'Antrean verifikasi Rewards berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/rewards/contributions
 * Membuat pengajuan kontribusi yang idempotent dari Attendance milik sendiri.
 */
export async function storeContribution(req, res) {
  const body = parseOrFail(createContributionSchema, req.body ?? {});

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const { contribution, created } = await createContribution({
      userId: req.user?.id,
      role: req.user?.role,
      attendanceId: body.data.attendanceId,
    });

    return successResponse(res, {
      statusCode: created ? 201 : 200,
      message: created
        ? 'Pengajuan kontribusi berhasil dibuat.'
        : 'Pengajuan kontribusi sudah ada.',
      data: { contribution, created },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/rewards/contributions/:id/verify
 * Keputusan Ketua RT atas satu pengajuan kontribusi.
 */
export async function verify(req, res) {
  const id = parseOrFail(contributionIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  const body = parseOrFail(verifyContributionSchema, req.body ?? {});

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const data = await verifyContribution({
      userId: req.user?.id,
      role: req.user?.role,
      contributionId: id.data,
      status: body.data.status,
      reason: body.data.reason,
    });

    return successResponse(res, {
      message: 'Keputusan kontribusi berhasil disimpan.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}
