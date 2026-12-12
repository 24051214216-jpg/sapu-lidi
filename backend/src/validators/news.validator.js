import { z } from 'zod';

import {
  NEWS_CATEGORIES,
  NEWS_SCOPE_VALUES,
  NEWS_STATUS_VALUES,
} from '../constants/news.js';

const gambarUrlSchema = z
  .string()
  .trim()
  .max(500, 'URL gambar maksimal 500 karakter.')
  .transform((value) => (value === '' ? null : value))
  .nullable()
  .optional();

export const createNewsSchema = z.object({
  judul: z.string()
    .trim()
    .min(5, 'Judul berita minimal 5 karakter.')
    .max(200, 'Judul berita maksimal 200 karakter.'),
  konten: z.string()
    .trim()
    .min(10, 'Isi berita minimal 10 karakter.')
    .max(5000, 'Isi berita maksimal 5000 karakter.'),
  kategori: z.enum(NEWS_CATEGORIES, {
    message: 'Kategori berita tidak dikenali.',
  }),
  gambarUrl: gambarUrlSchema,
});

export const updateNewsSchema = z
  .object({
    judul: z.string()
      .trim()
      .min(5, 'Judul berita minimal 5 karakter.')
      .max(200, 'Judul berita maksimal 200 karakter.')
      .optional(),
    konten: z.string()
      .trim()
      .min(10, 'Isi berita minimal 10 karakter.')
      .max(5000, 'Isi berita maksimal 5000 karakter.')
      .optional(),
    kategori: z.enum(NEWS_CATEGORIES, {
      message: 'Kategori berita tidak dikenali.',
    }).optional(),
    gambarUrl: gambarUrlSchema,
  })
  .refine(
    (data) =>
      data.judul !== undefined ||
      data.konten !== undefined ||
      data.kategori !== undefined ||
      data.gambarUrl !== undefined,
    {
      message: 'Tidak ada perubahan yang dikirim.',
    },
  );

export const updateNewsStatusSchema = z.object({
  status: z.enum(NEWS_STATUS_VALUES),
});

export const newsListQuerySchema = z.object({
  kategori: z.enum(NEWS_CATEGORIES, {
    message: 'Kategori berita tidak dikenali.',
  }).optional(),
  cakupan: z.enum(NEWS_SCOPE_VALUES).optional(),
  status: z.enum(NEWS_STATUS_VALUES).optional(),
  q: z
    .string()
    .trim()
    .max(100, 'Kata pencarian maksimal 100 karakter.')
    .transform((value) => (value === '' ? undefined : value))
    .optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

export const newsIdSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID berita tidak valid.',
  );

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
