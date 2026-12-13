import {
  createLetterRequest,
  getLetter,
  getLetterReceiptPdf,
  getOfficialLetterPdf,
  listLetterTypes,
  listLetters,
  updateLetterStatus as updateLetterStatusService,
  verifyLetterByToken,
} from '../services/letter.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  createLetterSchema,
  firstValidationMessage,
  letterIdSchema,
  letterListQuerySchema,
  updateLetterStatusSchema,
} from '../validators/letter.validator.js';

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
 * GET /api/v1/letters/types
 * Katalog kategori surat untuk form pengajuan.
 */
export function types(req, res) {
  return successResponse(res, {
    message: 'Jenis surat berhasil diambil.',
    data: listLetterTypes(),
  });
}

/**
 * GET /api/v1/letters
 * Warga: pengajuan miliknya. Ketua RT/Koordinator: seluruh pengajuan.
 */
export async function index(req, res) {
  const query = parseOrFail(letterListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listLetters({
      userId: req.user?.id,
      role: req.user?.role,
      status: query.data.status ?? null,
      limit: query.data.limit ?? 50,
    });

    return successResponse(res, {
      message: 'Daftar pengajuan surat berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/letters/:id
 * Detail pengajuan untuk pemilik atau pengurus berwenang.
 */
export async function show(req, res) {
  const id = parseOrFail(letterIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const letter = await getLetter({
      userId: req.user?.id,
      role: req.user?.role,
      letterId: id.data,
    });

    return successResponse(res, {
      message: 'Detail pengajuan surat berhasil diambil.',
      data: { letter },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/letters
 * Warga mengajukan surat baru.
 */
export async function store(req, res) {
  const body = parseOrFail(createLetterSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const letter = await createLetterRequest({
      userId: req.user?.id,
      role: req.user?.role,
      input: body.data,
    });

    return successResponse(res, {
      statusCode: 201,
      message: 'Pengajuan surat berhasil disimpan.',
      data: { letter },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/letters/:id/status
 * Ketua RT mengubah status pengajuan sesuai alur yang diizinkan.
 */
export async function updateStatus(req, res) {
  const id = parseOrFail(letterIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  const body = parseOrFail(updateLetterStatusSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const letter = await updateLetterStatusService({
      userId: req.user?.id,
      role: req.user?.role,
      letterId: id.data,
      status: body.data.status,
    });

    return successResponse(res, {
      message: 'Status pengajuan surat berhasil diperbarui.',
      data: { letter },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/letters/:id/pdf
 * PDF surat resmi (hanya setelah disetujui Ketua RT).
 */
export async function officialPdf(req, res) {
  const id = parseOrFail(letterIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const pdf = await getOfficialLetterPdf({
      userId: req.user?.id,
      role: req.user?.role,
      letterId: id.data,
    });

    res.setHeader('Content-Disposition', `attachment; filename="${pdf.downloadName}"`);

    return res.sendFile(pdf.absolutePath);
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/letters/:id/receipt.pdf
 * PDF bukti pengajuan untuk status apa pun.
 */
export async function receiptPdf(req, res) {
  const id = parseOrFail(letterIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const receipt = await getLetterReceiptPdf({
      userId: req.user?.id,
      role: req.user?.role,
      letterId: id.data,
    });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader(
      'Content-Disposition',
      `attachment; filename="${receipt.downloadName}"`,
    );

    return res.send(receipt.buffer);
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/letters/verify/:token
 * Ringkasan surat untuk verifikasi QR Code pada PDF resmi.
 */
export async function verifyByToken(req, res) {
  const token = String(req.params.token ?? '').trim();

  if (!token) {
    return res
      .status(400)
      .json({ success: false, message: 'Token QR wajib diisi.' });
  }

  try {
    const letter = await verifyLetterByToken(token);

    return successResponse(res, {
      message: 'Surat berhasil diverifikasi.',
      data: { letter },
    });
  } catch (error) {
    return sendError(res, error);
  }
}
