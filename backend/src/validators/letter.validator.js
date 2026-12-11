import { z } from 'zod';

import {
  LETTER_STATUS_VALUES,
  LETTER_TYPE_VALUES,
} from '../constants/letter.js';

export const createLetterSchema = z.object({
  jenisSurat: z.string()
    .trim()
    .refine(
      (value) => LETTER_TYPE_VALUES.includes(value),
      'Jenis surat tidak dikenali.',
    ),
  keperluan: z.string()
    .trim()
    .min(10, 'Keperluan minimal 10 karakter.')
    .max(500, 'Keperluan maksimal 500 karakter.'),
});

export const updateLetterStatusSchema = z.object({
  status: z.enum(LETTER_STATUS_VALUES),
});

export const letterListQuerySchema = z.object({
  status: z.enum(LETTER_STATUS_VALUES).optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

export const letterIdSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID pengajuan tidak valid.',
  );

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
