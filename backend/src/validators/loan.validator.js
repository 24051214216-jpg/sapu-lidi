import { z } from 'zod';

import { MAX_LOAN_QUANTITY } from '../constants/inventory.js';

const uuidSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID tidak valid.',
  );

function isDateOnly(value) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;

  const date = new Date(`${value}T00:00:00Z`);

  return !Number.isNaN(date.getTime())
    && date.toISOString().slice(0, 10) === value;
}

function daysBetween(start, end) {
  const startDate = new Date(`${start}T00:00:00Z`);
  const endDate = new Date(`${end}T00:00:00Z`);

  return Math.round(
    (endDate.getTime() - startDate.getTime()) / (24 * 60 * 60 * 1000),
  ) + 1;
}

const dateOnlySchema = z.string()
  .trim()
  .refine(isDateOnly, 'Format tanggal harus YYYY-MM-DD.');

export const createLoanSchema = z.object({
  assetId: uuidSchema,
  jumlahPinjam: z.number()
    .int('Jumlah pinjam harus bilangan bulat.')
    .min(1, 'Jumlah pinjam minimal 1.')
    .max(
      MAX_LOAN_QUANTITY,
      `Jumlah pinjam maksimal ${MAX_LOAN_QUANTITY}.`,
    ),
  tanggalMulai: dateOnlySchema,
  tanggalSelesai: dateOnlySchema,
}).superRefine((value, context) => {
  if (!isDateOnly(value.tanggalMulai) || !isDateOnly(value.tanggalSelesai)) {
    return;
  }

  const duration = daysBetween(value.tanggalMulai, value.tanggalSelesai);

  if (duration < 1) {
    context.addIssue({
      code: 'custom',
      path: ['tanggalSelesai'],
      message: 'Tanggal selesai tidak boleh sebelum tanggal mulai.',
    });
    return;
  }

  if (duration > 3) {
    context.addIssue({
      code: 'custom',
      path: ['tanggalSelesai'],
      message: 'Durasi peminjaman maksimal 3 hari.',
    });
  }
});

export const updateLoanStatusSchema = z.object({
  status: z.enum(['DIAJUKAN', 'DISETUJUI', 'DITOLAK', 'DIKEMBALIKAN']),
});

export const loanListQuerySchema = z.object({
  status: z.enum(['DIAJUKAN', 'DISETUJUI', 'DITOLAK', 'DIKEMBALIKAN'])
    .optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

export const loanIdSchema = uuidSchema;

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
