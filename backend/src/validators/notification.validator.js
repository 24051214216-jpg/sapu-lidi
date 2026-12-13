import { z } from 'zod';

export const notificationListQuerySchema = z.object({
  unreadOnly: z
    .enum(['true', 'false'])
    .optional()
    .transform((value) => value === 'true')
    .optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
  offset: z.coerce.number().int().min(0).optional(),
});

export const notificationIdSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID notifikasi tidak valid.',
  );

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
