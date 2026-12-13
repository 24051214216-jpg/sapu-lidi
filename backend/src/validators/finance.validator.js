import { z } from 'zod';

import { PAYMENT_DECISIONS } from '../constants/finance.js';

/**
 * Pengajuan pembayaran dikirim sebagai multipart/form-data:
 * field teks `invoiceId` dan `jumlah`, file bukti pada field `bukti`.
 */
export const createPaymentSchema = z.object({
  invoiceId: z.string()
    .trim()
    .regex(
      /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
      'ID tagihan tidak valid.',
    ),
  jumlah: z.coerce
    .number({ message: 'Jumlah pembayaran wajib diisi.' })
    .finite()
    .positive('Jumlah pembayaran harus lebih dari nol.')
    .max(999999999999, 'Jumlah pembayaran tidak wajar.'),
});

export const verifyPaymentSchema = z.object({
  status: z.enum(PAYMENT_DECISIONS, {
    message: 'Keputusan verifikasi harus DITERIMA atau DITOLAK.',
  }),
});

export const paymentIdSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID pembayaran tidak valid.',
  );

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
