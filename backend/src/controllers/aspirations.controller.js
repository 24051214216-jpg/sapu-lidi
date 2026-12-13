import {
  addAspirationComment,
  createAspiration,
  deleteAspiration,
  getAspirationDetail,
  getAspirationStatusHistory,
  listAspirations,
  supportAspiration,
  unsupportAspiration,
  updateAspiration,
  updateAspirationStatus,
} from '../services/aspiration.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  aspirationIdSchema,
  aspirationListQuerySchema,
  createAspirationCommentSchema,
  createAspirationSchema,
  firstValidationMessage,
  updateAspirationSchema,
  updateAspirationStatusSchema,
} from '../validators/aspiration.validator.js';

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
 * GET /api/v1/aspirations
 * Daftar aspirasi untuk semua pengguna terautentikasi.
 */
export async function index(req, res) {
  const query = parseOrFail(aspirationListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listAspirations({
      userId: req.user?.id,
      kategori: query.data?.kategori ?? null,
      status: query.data?.status ?? null,
      q: query.data?.q ?? null,
      mineOnly: query.data?.mineOnly ?? false,
      limit: query.data?.limit ?? 50,
      offset: query.data?.offset ?? 0,
    });

    return successResponse(res, {
      message: 'Daftar aspirasi berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/aspirations/:id
 * Detail aspirasi beserta komentarnya.
 */
export async function show(req, res) {
  const id = parseOrFail(aspirationIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const data = await getAspirationDetail({
      userId: req.user?.id,
      aspirationId: id.data,
    });

    return successResponse(res, {
      message: 'Detail aspirasi berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/aspirations
 * Warga mengajukan aspirasi baru.
 */
export async function store(req, res) {
  const body = parseOrFail(createAspirationSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const aspiration = await createAspiration({
      userId: req.user?.id,
      role: req.user?.role,
      input: body.data,
    });

    return successResponse(res, {
      statusCode: 201,
      message: 'Aspirasi berhasil diajukan.',
      data: { aspiration },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PUT /api/v1/aspirations/:id
 * Mengubah aspirasi sesuai kewenangan.
 */
export async function update(req, res) {
  const id = parseOrFail(aspirationIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  const body = parseOrFail(updateAspirationSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const aspiration = await updateAspiration({
      userId: req.user?.id,
      role: req.user?.role,
      aspirationId: id.data,
      input: body.data,
    });

    return successResponse(res, {
      message: 'Aspirasi berhasil diperbarui.',
      data: { aspiration },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * DELETE /api/v1/aspirations/:id
 * Mengarsipkan aspirasi secara lunak sesuai kewenangan.
 */
export async function remove(req, res) {
  const id = parseOrFail(aspirationIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const aspiration = await deleteAspiration({
      userId: req.user?.id,
      role: req.user?.role,
      aspirationId: id.data,
    });

    return successResponse(res, {
      message: 'Aspirasi berhasil dihapus.',
      data: { aspiration },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/aspirations/:id/support
 * Mendukung aspirasi sekali per pengguna.
 */
export async function support(req, res) {
  const id = parseOrFail(aspirationIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const aspiration = await supportAspiration({
      userId: req.user?.id,
      aspirationId: id.data,
    });

    return successResponse(res, {
      message: 'Dukungan berhasil diberikan.',
      data: { aspiration },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * DELETE /api/v1/aspirations/:id/support
 * Membatalkan dukungan sendiri.
 */
export async function unsupport(req, res) {
  const id = parseOrFail(aspirationIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const aspiration = await unsupportAspiration({
      userId: req.user?.id,
      aspirationId: id.data,
    });

    return successResponse(res, {
      message: 'Dukungan berhasil dibatalkan.',
      data: { aspiration },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/aspirations/:id/comments
 * Menambah komentar pada aspirasi.
 */
export async function createComment(req, res) {
  const id = parseOrFail(aspirationIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  const body = parseOrFail(createAspirationCommentSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const comment = await addAspirationComment({
      userId: req.user?.id,
      aspirationId: id.data,
      input: body.data,
    });

    return successResponse(res, {
      statusCode: 201,
      message: 'Komentar berhasil ditambahkan.',
      data: { comment },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/aspirations/:id/history
 * Riwayat perubahan status aspirasi.
 */
export async function history(req, res) {
  const id = parseOrFail(aspirationIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const data = await getAspirationStatusHistory({
      userId: req.user?.id,
      aspirationId: id.data,
    });

    return successResponse(res, {
      message: 'Riwayat status aspirasi berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/aspirations/:id/status
 * Ketua RT mengubah status beserta tanggapan/alasan opsional.
 */
export async function updateStatus(req, res) {
  const id = parseOrFail(aspirationIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  const body = parseOrFail(updateAspirationStatusSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const aspiration = await updateAspirationStatus({
      userId: req.user?.id,
      role: req.user?.role,
      aspirationId: id.data,
      status: body.data.status,
      alasan: body.data.alasan ?? null,
      tanggapan: body.data.tanggapan ?? null,
    });

    return successResponse(res, {
      message: 'Status aspirasi berhasil diperbarui.',
      data: { aspiration },
    });
  } catch (error) {
    return sendError(res, error);
  }
}
