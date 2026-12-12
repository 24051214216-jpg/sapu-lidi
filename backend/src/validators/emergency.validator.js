import { z } from 'zod';

import {
  SOS_CATEGORY_VALUES,
  SOS_STATUS_VALUES,
} from '../constants/emergency.js';

// Koordinat harus berupa angka finite dan berada di rentang
// yang sah untuk latitude ([-90, 90]) dan longitude ([-180, 180]).
const coordinate = (min, max, message) =>
  z.unknown().refine(
    (value) =>
      typeof value === 'number' &&
      Number.isFinite(value) &&
      value >= min &&
      value <= max,
    message,
  );

export const createEmergencySchema = z.object({
  kategori: z.string()
    .trim()
    .refine(
      (value) => SOS_CATEGORY_VALUES.includes(value),
      'Kategori laporan tidak dikenali.',
    ),
  latitude: coordinate(-90, 90, 'Koordinat latitude tidak valid.'),
  longitude: coordinate(-180, 180, 'Koordinat longitude tidak valid.'),
});

export const updateEmergencyStatusSchema = z.object({
  status: z.enum(SOS_STATUS_VALUES),
});

export const sosListQuerySchema = z.object({
  status: z.enum(SOS_STATUS_VALUES).optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

export const sosIdSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID laporan SOS tidak valid.',
  );

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
