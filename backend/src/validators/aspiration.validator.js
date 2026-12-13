import { z } from 'zod';

import {
  ASPIRATION_CATEGORIES,
  ASPIRATION_STATUS_VALUES,
} from '../constants/aspiration.js';

export const createAspirationSchema = z.object({
  judul: z.string()
    .trim()
    .min(5, 'Judul aspirasi minimal 5 karakter.')
    .max(150, 'Judul aspirasi maksimal 150 karakter.'),
  isi: z.string()
    .trim()
    .min(10, 'Isi aspirasi minimal 10 karakter.')
    .max(2000, 'Isi aspirasi maksimal 2000 karakter.'),
  kategori: z.enum(ASPIRATION_CATEGORIES, {
    message: 'Kategori aspirasi tidak dikenali.',
  }),
  gambarUrl: z
    .string()
    .trim()
    .max(500, 'URL gambar maksimal 500 karakter.')
    .transform((value) => (value === '' ? null : value))
    .nullable()
    .optional(),
  gambarCaption: z
    .string()
    .trim()
    .max(200, 'Keterangan gambar maksimal 200 karakter.')
    .transform((value) => (value === '' ? null : value))
    .nullable()
    .optional(),
});

export const updateAspirationSchema = z
  .object({
    judul: z.string()
      .trim()
      .min(5, 'Judul aspirasi minimal 5 karakter.')
      .max(150, 'Judul aspirasi maksimal 150 karakter.')
      .optional(),
    isi: z.string()
      .trim()
      .min(10, 'Isi aspirasi minimal 10 karakter.')
      .max(2000, 'Isi aspirasi maksimal 2000 karakter.')
      .optional(),
    kategori: z.enum(ASPIRATION_CATEGORIES, {
      message: 'Kategori aspirasi tidak dikenali.',
    }).optional(),
    gambarUrl: z
      .string()
      .trim()
      .max(500, 'URL gambar maksimal 500 karakter.')
      .transform((value) => (value === '' ? null : value))
      .nullable()
      .optional(),
    gambarCaption: z
      .string()
      .trim()
      .max(200, 'Keterangan gambar maksimal 200 karakter.')
      .transform((value) => (value === '' ? null : value))
      .nullable()
      .optional(),
  })
  .refine(
    (data) =>
      data.judul !== undefined ||
      data.isi !== undefined ||
      data.kategori !== undefined ||
      data.gambarUrl !== undefined ||
      data.gambarCaption !== undefined,
    {
      message: 'Tidak ada perubahan yang dikirim.',
    },
  );

export const createAspirationCommentSchema = z.object({
  isi: z.string()
    .trim()
    .min(1, 'Komentar tidak boleh kosong.')
    .max(1000, 'Komentar maksimal 1000 karakter.'),
});

export const updateAspirationStatusSchema = z.object({
  status: z.enum(ASPIRATION_STATUS_VALUES),
  alasan: z
    .string()
    .trim()
    .max(500, 'Alasan maksimal 500 karakter.')
    .transform((value) => (value === '' ? null : value))
    .nullable()
    .optional(),
  tanggapan: z
    .string()
    .trim()
    .max(2000, 'Tanggapan maksimal 2000 karakter.')
    .transform((value) => (value === '' ? null : value))
    .nullable()
    .optional(),
});

export const aspirationListQuerySchema = z.object({
  kategori: z.enum(ASPIRATION_CATEGORIES, {
    message: 'Kategori aspirasi tidak dikenali.',
  }).optional(),
  status: z.enum(ASPIRATION_STATUS_VALUES).optional(),
  q: z
    .string()
    .trim()
    .max(100, 'Kata pencarian maksimal 100 karakter.')
    .transform((value) => (value === '' ? undefined : value))
    .optional(),
  mineOnly: z
    .enum(['true', 'false'])
    .optional()
    .transform((value) => value === 'true')
    .optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
  offset: z.coerce.number().int().min(0).optional(),
});

export const aspirationIdSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID aspirasi tidak valid.',
  );

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
