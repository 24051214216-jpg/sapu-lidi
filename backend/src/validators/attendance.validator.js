import { z } from 'zod';

// Field multipart selalu berupa string; koordinat dikonversi ke angka
// lalu diperiksa finite dan berada dalam rentang sah. String kosong
// ditolak secara eksplisit (Number('') bernilai 0).
const coordinate = (min, max, message) =>
  z
    .union([z.string(), z.number()])
    .transform((value) =>
      typeof value === 'string' && value.trim() === ''
        ? Number.NaN
        : Number(value),
    )
    .refine(
      (value) => Number.isFinite(value) && value >= min && value <= max,
      message,
    );

export const createAttendanceSchema = z.object({
  eventId: z.string()
    .trim()
    .regex(
      /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
      'ID kegiatan tidak valid.',
    ),
  latitude: coordinate(-90, 90, 'Koordinat latitude tidak valid.'),
  longitude: coordinate(-180, 180, 'Koordinat longitude tidak valid.'),
  isMocked: z
    .enum(['true', 'false'], { message: 'Flag isMocked tidak valid.' })
    .transform((value) => value === 'true')
    .optional()
    .default(false),
});

export const attendanceListQuerySchema = z.object({
  eventId: z.string()
    .trim()
    .regex(
      /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
      'ID kegiatan tidak valid.',
    )
    .optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

export const attendanceIdSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID absensi tidak valid.',
  );

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
