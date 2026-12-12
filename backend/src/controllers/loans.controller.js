import {
  createLoanRequest,
  listLoans,
  updateLoanStatus as updateLoanStatusService,
} from '../services/loan.service.js';
import { successResponse } from '../utils/api_response.js';
import {
  createLoanSchema,
  firstValidationMessage,
  loanIdSchema,
  loanListQuerySchema,
  updateLoanStatusSchema,
} from '../validators/loan.validator.js';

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
 * GET /api/v1/loans
 * Warga: permohonan miliknya. Ketua RT/Koordinator: seluruh permohonan.
 */
export async function index(req, res) {
  const query = parseOrFail(loanListQuerySchema, req.query);

  if (query.error) {
    return res.status(400).json({ success: false, message: query.error });
  }

  try {
    const data = await listLoans({
      userId: req.user?.id,
      role: req.user?.role,
      status: query.data.status ?? null,
      limit: query.data.limit ?? 50,
    });

    return successResponse(res, {
      message: 'Daftar peminjaman berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * POST /api/v1/loans
 * Warga mengajukan peminjaman aset.
 */
export async function store(req, res) {
  const body = parseOrFail(createLoanSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const loan = await createLoanRequest({
      userId: req.user?.id,
      role: req.user?.role,
      input: body.data,
    });

    return successResponse(res, {
      statusCode: 201,
      message: 'Pengajuan peminjaman berhasil disimpan.',
      data: { loan },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/loans/:id/status
 * Ketua RT menyetujui, menolak, atau menerima pengembalian.
 */
export async function updateStatus(req, res) {
  const id = parseOrFail(loanIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  const body = parseOrFail(updateLoanStatusSchema, req.body);

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const loan = await updateLoanStatusService({
      userId: req.user?.id,
      role: req.user?.role,
      loanId: id.data,
      status: body.data.status,
    });

    return successResponse(res, {
      message: 'Status peminjaman berhasil diperbarui.',
      data: { loan },
    });
  } catch (error) {
    return sendError(res, error);
  }
}
