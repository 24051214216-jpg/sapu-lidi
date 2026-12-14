import {
  createNews,
  deleteNews,
  getNews,
  listNews,
  updateNews,
  updateNewsStatus,
} from '../services/news.service.js';
import { getExternalNews } from '../services/external_news.service.js';
import { successResponse } from '../utils/api_response.js';
import { externalNewsQuerySchema } from '../validators/external_news.validator.js';
import {
  createNewsSchema,
  firstValidationMessage,
  newsIdSchema,
  newsListQuerySchema,
  updateNewsSchema,
  updateNewsStatusSchema,
} from '../validators/news.validator.js';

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
 * GET /api/v1/news/external
 * Warta terkini dari kanal RSS resmi media. Terpisah dari berita RT.
 */
export async function externalIndex(req, res) {
  const query = parseOrFail(externalNewsQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await getExternalNews({
      limit: query.data?.limit,
      sumber: query.data?.sumber ?? null,
      q: query.data?.q ?? null,
    });

    return successResponse(res, {
      message: 'Warta terkini berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/news
 * Warga: berita TERBIT. Pengurus: semua status, dapat difilter.
 */
export async function index(req, res) {
  const query = parseOrFail(newsListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listNews({
      userId: req.user?.id,
      role: req.user?.role,
      kategori: query.data?.kategori ?? null,
      cakupan: query.data?.cakupan ?? null,
      q: query.data?.q ?? null,
      status: query.data?.status ?? null,
      limit: query.data?.limit ?? 50,
    });

    return successResponse(res, {
      message: 'Daftar berita berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/news/:id
 * Detail berita; yang belum terbit hanya untuk pengurus.
 */
export async function show(req, res) {
  const id = parseOrFail(newsIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const news = await getNews({
      userId: req.user?.id,
      role: req.user?.role,
      newsId: id.data,
    });

    return successResponse(res, {
      message: 'Detail berita berhasil diambil.',
      data: { news },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/news
 * Pengurus menerbitkan langsung; warga mengirim kabar untuk diverifikasi.
 */
export async function store(req, res) {
  const body = parseOrFail(createNewsSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const news = await createNews({
      userId: req.user?.id,
      role: req.user?.role,
      input: body.data,
    });

    return successResponse(res, {
      statusCode: 201,
      message: 'Berita berhasil disimpan.',
      data: { news },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PUT /api/v1/news/:id
 * Mengubah judul/isi/kategori/gambar sesuai kewenangan.
 */
export async function update(req, res) {
  const id = parseOrFail(newsIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  const body = parseOrFail(updateNewsSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const news = await updateNews({
      userId: req.user?.id,
      role: req.user?.role,
      newsId: id.data,
      input: body.data,
    });

    return successResponse(res, {
      message: 'Berita berhasil diperbarui.',
      data: { news },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/news/:id/status
 * Pengurus menerbitkan, menolak, atau menarik berita.
 */
export async function updateStatus(req, res) {
  const id = parseOrFail(newsIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  const body = parseOrFail(updateNewsStatusSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const news = await updateNewsStatus({
      userId: req.user?.id,
      role: req.user?.role,
      newsId: id.data,
      status: body.data.status,
    });

    return successResponse(res, {
      message: 'Status berita berhasil diperbarui.',
      data: { news },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * DELETE /api/v1/news/:id
 * Mengarsipkan berita secara lunak sesuai kewenangan.
 */
export async function remove(req, res) {
  const id = parseOrFail(newsIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const news = await deleteNews({
      userId: req.user?.id,
      role: req.user?.role,
      newsId: id.data,
    });

    return successResponse(res, {
      message: 'Berita berhasil dihapus.',
      data: { news },
    });
  } catch (error) {
    return sendError(res, error);
  }
}
