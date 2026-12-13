import {
  createSosRequest,
  getEmergencyContacts,
  listSosRequests,
  updateSosRequestStatus,
} from '../services/emergency.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  createEmergencySchema,
  firstValidationMessage,
  sosIdSchema,
  sosListQuerySchema,
  updateEmergencyStatusSchema,
} from '../validators/emergency.validator.js';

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
 * GET /api/v1/emergencies/contacts
 * Kontak darurat lingkungan dari data pengguna nyata.
 */
export async function contacts(req, res) {
  try {
    const data = await getEmergencyContacts();

    return successResponse(res, {
      message: 'Kontak darurat berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/emergencies
 * Warga: laporan miliknya. Peran yang dapat melihat semua:
 * KETUA_RT, KOORDINATOR, dan PETUGAS_KEAMANAN.
 */
export async function index(req, res) {
  const query = parseOrFail(sosListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listSosRequests({
      userId: req.user?.id,
      role: req.user?.role,
      status: query.data?.status ?? null,
      limit: query.data?.limit ?? 50,
    });

    return successResponse(res, {
      message: 'Daftar laporan SOS berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/emergencies
 * Warga mengirim laporan SOS baru. Hanya warga yang boleh mengirim.
 */
export async function store(req, res) {
  const body = parseOrFail(createEmergencySchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const sosRequest = await createSosRequest({
      userId: req.user?.id,
      role: req.user?.role,
      input: body.data,
    });

    return successResponse(res, {
      statusCode: 201,
      message: 'Laporan SOS berhasil disimpan.',
      data: { sosRequest },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/emergencies/:id/status
 * Peran yang dapat mengubah status (KETUA_RT, PETUGAS_KEAMANAN)
 * mengikuti transisi yang diizinkan.
 */
export async function updateStatus(req, res) {
  const id = parseOrFail(sosIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  const body = parseOrFail(updateEmergencyStatusSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const sosRequest = await updateSosRequestStatus({
      userId: req.user?.id,
      role: req.user?.role,
      sosId: id.data,
      status: body.data.status,
    });

    return successResponse(res, {
      message: 'Status laporan SOS berhasil diperbarui.',
      data: { sosRequest },
    });
  } catch (error) {
    return sendError(res, error);
  }
}
