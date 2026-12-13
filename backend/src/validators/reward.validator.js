import { z } from 'zod';

import { CONTRIBUTION_DECISIONS } from '../constants/rewards.js';

const uuidMessage = (label) => `${label} tidak valid.`;

const uuid = (label) =>
  z
    .string()
    .trim()
    .regex(
      /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
      uuidMessage(label),
    );

export const createContributionSchema = z.object({
  attendanceId: uuid('ID absensi'),
});

export const verifyContributionSchema = z.object({
  status: z.enum(CONTRIBUTION_DECISIONS, {
    message: 'Status keputusan verifikasi tidak valid.',
  }),
  reason: z
    .string()
    .trim()
    .max(500, 'Alasan maksimal 500 karakter.')
    .transform((value) => (value === '' ? undefined : value))
    .optional(),
});

export const contributionIdSchema = uuid('ID pengajuan kontribusi');

export const rewardListQuerySchema = z.object({
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
