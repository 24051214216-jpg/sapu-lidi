import { z } from 'zod';

import { EVENT_STATUS_VALUES } from '../constants/event.js';

export const eventListQuerySchema = z.object({
  status: z.enum(EVENT_STATUS_VALUES).optional(),
  // 'true' berarti hanya kegiatan yang sedang berlangsung, memiliki
  // koordinat, dan relevan untuk absensi.
  attendanceOpen: z
    .enum(['true', 'false'])
    .optional()
    .transform((value) => value === 'true')
    .optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

export const eventIdSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID kegiatan tidak valid.',
  );

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
