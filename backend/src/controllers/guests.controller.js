import {
  createGuestReport,
  checkoutGuest as checkoutGuestService,
  listGuests,
} from '../services/guest.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  createGuestSchema,
  firstValidationMessage,
  guestIdSchema,
  guestListQuerySchema,
} from '../validators/guest.validator.js';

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
 * GET /api/v1/guests
 * Warga: tamu miliknya. Pengurus/keamanan: seluruh laporan tamu.
 */
export async function index(req, res) {
  const query = parseOrFail(guestListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listGuests({
      userId: req.user?.id,
      role: req.user?.role,
      status: query.data.status ?? null,
      limit: query.data.limit ?? 50,
    });

    return successResponse(res, {
      message: 'Daftar tamu berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/guests
 * Mencatat laporan tamu baru untuk rumah warga yang sedang login.
 */
export async function store(req, res) {
  const body = parseOrFail(createGuestSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const guest = await createGuestReport({
      userId: req.user?.id,
      role: req.user?.role,
      input: body.data,
    });

    return successResponse(res, {
      statusCode: 201,
      message: 'Laporan tamu berhasil disimpan.',
      data: { guest },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/guests/:id/checkout
 * Menandai kunjungan tamu sebagai selesai.
 */
export async function checkout(req, res) {
  const id = parseOrFail(guestIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const guest = await checkoutGuestService({
      userId: req.user?.id,
      role: req.user?.role,
      guestId: id.data,
    });

    return successResponse(res, {
      message: 'Kunjungan tamu ditandai selesai.',
      data: { guest },
    });
  } catch (error) {
    return sendError(res, error);
  }
}
