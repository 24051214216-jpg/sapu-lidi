import {
  getUnreadCount,
  listNotifications,
  markAllNotificationsRead,
  markNotificationRead,
} from '../services/notification.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  firstValidationMessage,
  notificationIdSchema,
  notificationListQuerySchema,
} from '../validators/notification.validator.js';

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
 * GET /api/v1/notifications
 * Daftar notifikasi milik pengguna yang sedang login.
 */
export async function index(req, res) {
  const query = parseOrFail(notificationListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listNotifications({
      userId: req.user?.id,
      unreadOnly: query.data?.unreadOnly ?? false,
      limit: query.data?.limit ?? 50,
      offset: query.data?.offset ?? 0,
    });

    return successResponse(res, {
      message: 'Daftar notifikasi berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/notifications/unread-count
 * Jumlah notifikasi yang belum dibaca.
 */
export async function unreadCount(req, res) {
  try {
    const data = await getUnreadCount({ userId: req.user?.id });

    return successResponse(res, {
      message: 'Jumlah notifikasi belum dibaca berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/notifications/read-all
 * Menandai seluruh notifikasi sebagai dibaca.
 */
export async function readAll(req, res) {
  try {
    const data = await markAllNotificationsRead({ userId: req.user?.id });

    return successResponse(res, {
      message: 'Seluruh notifikasi ditandai telah dibaca.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/notifications/:id/read
 * Menandai satu notifikasi sebagai dibaca.
 */
export async function readOne(req, res) {
  const id = parseOrFail(notificationIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const notification = await markNotificationRead({
      userId: req.user?.id,
      notificationId: id.data,
    });

    return successResponse(res, {
      message: 'Notifikasi ditandai telah dibaca.',
      data: { notification },
    });
  } catch (error) {
    return sendError(res, error);
  }
}
