import {
  PAYMENT_STATUS,
  PAYMENT_STATUS_LABEL,
} from '../constants/finance.js';
import {
  canSubmitPayment,
  canVerifyPayment,
  canViewPaymentProof,
} from '../policies/finance.policy.js';
import * as financeRepository from '../repositories/finance.repository.js';
import * as paymentRepository from '../repositories/payment.repository.js';
import { formatPeriode, INVOICE_STATUS } from './finance.service.js';
import { AppError } from '../utils/app_error.js';
import { withTransaction } from '../utils/transaction.js';

function isoOrNull(value) {
  if (!value) return null;
  const date = value instanceof Date ? value : new Date(value);
  return Number.isNaN(date.getTime()) ? null : date.toISOString();
}

export function formatPayment(row) {
  return {
    id: row.id,
    invoiceId: row.invoiceId,
    periode: formatPeriode(row.bulan, row.tahun),
    jumlah: Number(row.jumlah ?? 0),
    status: row.status,
    statusLabel: PAYMENT_STATUS_LABEL[row.status] ?? row.status,
    hasBukti: Boolean(row.buktiTransfer),
    namaPembayar: row.namaPembayar ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    createdAt: isoOrNull(row.createdAt),
  };
}

/**
 * Mengajukan pembayaran iuran dengan berkas bukti transfer.
 * Pembayaran harus melunasi seluruh tagihan; tagihan berubah menjadi
 * MENUNGGU_VERIFIKASI dalam transaksi yang sama.
 */
export async function submitPayment(
  { userId, role, invoiceId, jumlah, buktiFilename },
  dependencies = {},
) {
  const payments = dependencies.payments ?? paymentRepository;
  const finance = dependencies.finance ?? financeRepository;
  const runTransaction = dependencies.transactionRunner ?? withTransaction;

  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canSubmitPayment(role)) {
    throw new AppError(
      'Hanya warga yang dapat mengajukan pembayaran iuran.',
      403,
    );
  }

  if (!buktiFilename) {
    throw new AppError('Bukti transfer wajib dilampirkan.', 400);
  }

  return runTransaction(async (client) => {
    const invoice = await finance.findInvoiceByIdForUpdate(invoiceId, client);

    if (!invoice) {
      throw new AppError('Tagihan tidak ditemukan.', 404);
    }

    if (invoice.userId !== userId) {
      throw new AppError('Tagihan ini bukan milik kamu.', 403);
    }

    if (invoice.status === INVOICE_STATUS.LUNAS) {
      throw new AppError('Tagihan ini sudah lunas.', 409);
    }

    if (invoice.status === INVOICE_STATUS.MENUNGGU_VERIFIKASI) {
      throw new AppError(
        'Pembayaran untuk tagihan ini sedang menunggu verifikasi pengurus.',
        409,
      );
    }

    if (invoice.status !== INVOICE_STATUS.BELUM_BAYAR) {
      throw new AppError(
        `Tagihan berstatus ${invoice.status} tidak dapat dibayar.`,
        409,
      );
    }

    const totalTagihan = Number(invoice.totalTagihan ?? 0);

    if (Number(jumlah) !== totalTagihan) {
      throw new AppError(
        `Jumlah pembayaran harus sama dengan total tagihan (${totalTagihan}).`,
        400,
      );
    }

    const payment = await payments.createPayment(
      {
        invoiceId: invoice.id,
        userId,
        jumlah: totalTagihan,
        buktiTransfer: buktiFilename,
      },
      client,
    );

    await finance.updateInvoiceStatus(
      invoice.id,
      INVOICE_STATUS.MENUNGGU_VERIFIKASI,
      client,
    );

    return formatPayment(payment);
  });
}

/** Antrean pembayaran yang menunggu keputusan pengurus. */
export async function listPendingPayments(
  { role },
  repository = paymentRepository,
) {
  if (!canVerifyPayment(role)) {
    throw new AppError(
      'Hanya pengurus yang dapat melihat antrean verifikasi pembayaran.',
      403,
    );
  }

  const rows = await repository.findPendingPayments(50);

  return { payments: rows.map(formatPayment), total: rows.length };
}

/**
 * Keputusan pengurus atas satu pembayaran.
 * DITERIMA: pembayaran diterima, tagihan lunas, kas bertambah.
 * DITOLAK: pembayaran ditolak, tagihan kembali BELUM_BAYAR.
 */
export async function verifyPayment(
  { userId, role, paymentId, status },
  dependencies = {},
) {
  const payments = dependencies.payments ?? paymentRepository;
  const finance = dependencies.finance ?? financeRepository;
  const runTransaction = dependencies.transactionRunner ?? withTransaction;

  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canVerifyPayment(role)) {
    throw new AppError(
      'Hanya pengurus (Ketua RT/Koordinator) yang dapat memverifikasi pembayaran.',
      403,
    );
  }

  return runTransaction(async (client) => {
    const payment = await payments.findPaymentByIdForUpdate(paymentId, client);

    if (!payment) {
      throw new AppError('Pembayaran tidak ditemukan.', 404);
    }

    if (payment.status !== PAYMENT_STATUS.PENDING) {
      throw new AppError(
        `Pembayaran ini sudah berstatus ${PAYMENT_STATUS_LABEL[payment.status] ?? payment.status}.`,
        409,
      );
    }

    const invoice = await finance.findInvoiceByIdForUpdate(
      payment.invoiceId,
      client,
    );

    if (!invoice) {
      throw new AppError('Tagihan pembayaran tidak ditemukan.', 404);
    }

    const updated = await payments.updatePaymentStatus(
      payment.id,
      status,
      client,
    );

    if (status === PAYMENT_STATUS.DITERIMA) {
      await finance.updateInvoiceStatus(invoice.id, INVOICE_STATUS.LUNAS, client);
      await finance.insertCashEntry(
        {
          jumlah: Number(payment.jumlah ?? 0),
          tipe: 'MASUK',
          keterangan:
            `Pembayaran iuran ${formatPeriode(invoice.bulan, invoice.tahun)}` +
            ` oleh ${payment.namaPembayar ?? 'warga'}`,
        },
        client,
      );
    } else if (invoice.status === INVOICE_STATUS.MENUNGGU_VERIFIKASI) {
      await finance.updateInvoiceStatus(
        invoice.id,
        INVOICE_STATUS.BELUM_BAYAR,
        client,
      );
    }

    return formatPayment(updated);
  });
}

/** Baris pembayaran untuk izin melihat berkas bukti transfer. */
export async function getPaymentForProof(
  { userId, role, paymentId },
  repository = paymentRepository,
) {
  const payment = await repository.findPaymentById(paymentId);

  if (!payment) {
    throw new AppError('Pembayaran tidak ditemukan.', 404);
  }

  if (payment.userId !== userId && !canViewPaymentProof(role)) {
    throw new AppError('Kamu tidak berhak melihat bukti pembayaran ini.', 403);
  }

  return payment;
}
