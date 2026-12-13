import fs from 'node:fs';

import { getFinanceSummary } from '../services/finance.service.js';
import {
  generateCashReportPdf,
  getFinanceContacts,
} from '../services/cash_report.service.js';
import {
  getPaymentForProof,
  listPendingPayments as listPendingPaymentsService,
  submitPayment as submitPaymentService,
  verifyPayment as verifyPaymentService,
} from '../services/payment.service.js';
import { resolvePaymentProofPath } from '../config/upload.config.js';
import {
  createPaymentSchema,
  firstValidationMessage,
  paymentIdSchema,
  verifyPaymentSchema,
} from '../validators/finance.validator.js';
import { successResponse } from '../utils/api_response.js';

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

/**
 * GET /api/v1/finance/summary
 * Ringkasan kas lingkungan, tagihan aktif, dan riwayat pembayaran warga.
 */
export async function summary(req, res) {
  try {
    const data = await getFinanceSummary(req.user?.id);

    return successResponse(res, {
      message: 'Ringkasan keuangan berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

function parseOrFail(schema, value) {
  const result = schema.safeParse(value);

  if (!result.success) {
    return { error: firstValidationMessage(result.error) };
  }

  return { data: result.data };
}

function removeUploadedFile(req) {
  if (req.file?.path) {
    fs.rmSync(req.file.path, { force: true });
  }
}

/**
 * POST /api/v1/finance/payments
 * Warga mengajukan pembayaran iuran dengan bukti transfer (multipart).
 */
export async function submitPayment(req, res) {
  const body = parseOrFail(createPaymentSchema, req.body);

  if (body.error) {
    removeUploadedFile(req);
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const payment = await submitPaymentService({
      userId: req.user?.id,
      role: req.user?.role,
      invoiceId: body.data.invoiceId,
      jumlah: body.data.jumlah,
      buktiFilename: req.file?.filename ?? null,
    });

    return successResponse(res, {
      statusCode: 201,
      message: 'Pembayaran berhasil diajukan dan menunggu verifikasi pengurus.',
      data: { payment },
    });
  } catch (error) {
    removeUploadedFile(req);
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/finance/payments/pending
 * Antrean pembayaran menunggu verifikasi (pengurus).
 */
export async function pendingPayments(req, res) {
  try {
    const data = await listPendingPaymentsService({ role: req.user?.role });

    return successResponse(res, {
      message: 'Antrean pembayaran berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * PATCH /api/v1/finance/payments/:id/verify
 * Pengurus menerima atau menolak satu pembayaran.
 */
export async function verifyPayment(req, res) {
  const id = parseOrFail(paymentIdSchema, req.params.id);
  const body = parseOrFail(verifyPaymentSchema, req.body);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  if (body.error) {
    return res.status(400).json({ success: false, message: body.error });
  }

  try {
    const payment = await verifyPaymentService({
      userId: req.user?.id,
      role: req.user?.role,
      paymentId: id.data,
      status: body.data.status,
    });

    return successResponse(res, {
      message: 'Status pembayaran berhasil diperbarui.',
      data: { payment },
    });
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/finance/payments/:id/proof
 * Berkas bukti transfer untuk pemilik atau pengurus.
 */
export async function paymentProof(req, res) {
  const id = parseOrFail(paymentIdSchema, req.params.id);

  if (id.error) {
    return res.status(400).json({ success: false, message: id.error });
  }

  try {
    const payment = await getPaymentForProof({
      userId: req.user?.id,
      role: req.user?.role,
      paymentId: id.data,
    });

    const absolutePath = resolvePaymentProofPath(payment.buktiTransfer);

    if (!absolutePath || !fs.existsSync(absolutePath)) {
      return res
        .status(404)
        .json({ success: false, message: 'Berkas bukti transfer tidak ditemukan.' });
    }

    return res.sendFile(absolutePath);
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/finance/cash-report.pdf
 * PDF laporan kas dari data server.
 */
export async function cashReport(req, res) {
  try {
    const pdf = await generateCashReportPdf();

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader(
      'Content-Disposition',
      'attachment; filename="laporan-kas-sapulidi.pdf"',
    );

    return res.send(pdf);
  } catch (error) {
    return sendError(res, error);
  }
}

/**
 * GET /api/v1/finance/contacts
 * Kontak pengurus keuangan dari data pengguna.
 */
export async function contacts(req, res) {
  try {
    const data = await getFinanceContacts();

    return successResponse(res, {
      message: 'Kontak pengurus berhasil diambil.',
      data,
    });
  } catch (error) {
    return sendError(res, error);
  }
}
