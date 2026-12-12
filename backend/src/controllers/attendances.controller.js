import fs from 'node:fs';

import {
  createAttendance,
  getAttendancePhoto,
  listAttendances,
} from '../services/attendance.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  attendanceIdSchema,
  attendanceListQuerySchema,
  createAttendanceSchema,
  firstValidationMessage,
} from '../validators/attendance.validator.js';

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

function discardUploadedFile(req) {
  if (!req.file?.path) return;

  try {
    fs.rmSync(req.file.path, { force: true });
  } catch {
    // Pembersihan best-effort.
  }
}

/**
 * GET /api/v1/attendances
 * Warga: absensi miliknya. Petugas berwenang: seluruh absensi.
 */
export async function index(req, res) {
  const query = parseOrFail(attendanceListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listAttendances({
      userId: req.user?.id,
      role: req.user?.role,
      eventId: query.data?.eventId ?? null,
      limit: query.data?.limit ?? 50,
    });

    return successResponse(res, {
      message: 'Daftar absensi berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/attendances
 * Warga mencatat absensi dengan foto selfie (multipart).
 * Berkas yang gagal divalidasi dihapus dari storage.
 */
export async function store(req, res) {
  const body = parseOrFail(createAttendanceSchema, req.body ?? {});

  if (body.error) {
    discardUploadedFile(req);
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const attendance = await createAttendance({
      userId: req.user?.id,
      role: req.user?.role,
      input: body.data,
      photo: req.file ? { filename: req.file.filename } : null,
    });

    return successResponse(res, {
      statusCode: 201,
      message: 'Absensi berhasil dicatat.',
      data: { attendance },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/attendances/:id/photo
 * Foto selfie hanya melalui endpoint terautentikasi ini.
 */
export async function photo(req, res) {
  const id = parseOrFail(attendanceIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const { filePath } = await getAttendancePhoto({
      userId: req.user?.id,
      role: req.user?.role,
      attendanceId: id.data,
    });

    if (!fs.existsSync(filePath)) {
      return res.status(404).json({
        success: false,
        message: 'Foto absensi tidak ditemukan.',
      });
    }

    const mimeType = filePath.toLowerCase().endsWith('.webp')
      ? 'image/webp'
      : 'image/jpeg';

    res.setHeader('Content-Type', mimeType);
    res.setHeader('Cache-Control', 'private, no-store');

    return fs.createReadStream(filePath).pipe(res);
  } catch (error) {
    return sendError(res, error);
  }
}
