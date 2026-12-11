import { z } from 'zod';

export const GUEST_STATUS = Object.freeze({
  MENGINAP: 'MENGINAP',
  SELESAI: 'SELESAI',
});

// Nilai hubungan harus sama dengan pilihan pada form Flutter.
export const HUBUNGAN_OPTIONS = Object.freeze([
  'Keluarga / Kerabat Kandung',
  'Teman / Rekan Kerja',
  'Pekerja / Tukang Bangunan',
  'Tamu Bisnis / Kedinasan',
  'Lainnya',
]);

const dateOnlySchema = z.string()
  .trim()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Format tanggal harus YYYY-MM-DD.')
  .refine((value) => {
    const date = new Date(`${value}T00:00:00Z`);
    return !Number.isNaN(date.getTime())
      && date.toISOString().slice(0, 10) === value;
  }, 'Tanggal tidak valid.');

export const createGuestSchema = z.object({
  namaTamu: z.string()
    .trim()
    .min(3, 'Nama tamu minimal 3 karakter.')
    .max(100, 'Nama tamu maksimal 100 karakter.'),
  nikTamu: z.string()
    .trim()
    .regex(/^\d{16}$/, 'NIK tamu harus 16 digit angka.'),
  hubungan: z.string()
    .trim()
    .refine(
      (value) => HUBUNGAN_OPTIONS.includes(value),
      'Hubungan tamu tidak dikenali.',
    ),
  tglMulai: dateOnlySchema,
  tglSelesai: dateOnlySchema,
}).refine(
  (data) => data.tglSelesai > data.tglMulai,
  {
    message: 'Tanggal selesai harus setelah tanggal mulai.',
    path: ['tglSelesai'],
  },
);

export const guestListQuerySchema = z.object({
  status: z.enum([
    GUEST_STATUS.MENGINAP,
    GUEST_STATUS.SELESAI,
  ]).optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

export const guestIdSchema = z.string()
  .trim()
  .regex(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,
    'ID tamu tidak valid.',
  );

/** Mengubah hasil Zod menjadi pesan error pertama yang ramah pengguna. */
export function firstValidationMessage(error) {
  return error?.issues?.[0]?.message ?? 'Data yang dikirim tidak valid.';
}
