import { z } from 'zod';

import {
  EXTERNAL_NEWS_DEFAULT_LIMIT,
  EXTERNAL_NEWS_MAX_LIMIT,
} from '../constants/external_news.js';

export const externalNewsQuerySchema = z.object({
  sumber: z
    .string()
    .trim()
    .max(60, 'Nama sumber maksimal 60 karakter.')
    .transform((value) => (value === '' ? undefined : value))
    .optional(),
  q: z
    .string()
    .trim()
    .max(100, 'Kata pencarian maksimal 100 karakter.')
    .transform((value) => (value === '' ? undefined : value))
    .optional(),
  limit: z.coerce
    .number()
    .int()
    .min(1)
    .max(EXTERNAL_NEWS_MAX_LIMIT)
    .default(EXTERNAL_NEWS_DEFAULT_LIMIT),
});
