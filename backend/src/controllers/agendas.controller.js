import { getEvent, listEvents } from '../services/agenda.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  eventIdSchema,
  eventListQuerySchema,
  firstValidationMessage,
} from '../validators/agenda.validator.js';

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
 * GET /api/v1/events
 * Daftar kegiatan untuk semua pengguna terautentikasi.
 */
export async function index(req, res) {
  const query = parseOrFail(eventListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listEvents({
      userId: req.user?.id,
      role: req.user?.role,
      status: query.data?.status ?? null,
      attendanceOpen: query.data?.attendanceOpen ?? false,
      limit: query.data?.limit ?? 50,
    });

    return successResponse(res, {
      message: 'Daftar kegiatan berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/events/:id
 * Detail satu kegiatan.
 */
export async function show(req, res) {
  const id = parseOrFail(eventIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const event = await getEvent({
      userId: req.user?.id,
      role: req.user?.role,
      eventId: id.data,
    });

    return successResponse(res, {
      message: 'Detail kegiatan berhasil diambil.',
      data: { event },
    });
  } catch (error) {
    return sendError(res, error);
  }
}
