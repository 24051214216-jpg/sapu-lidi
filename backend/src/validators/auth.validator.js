import { z } from 'zod';

import {
  isValidPhoneNumber,
  normalizePhoneNumber,
} from '../utils/phone.js';

const phoneSchema = z.string()
  .trim()
  .min(1, 'Nomor HP wajib diisi.')
  .max(30, 'Nomor HP terlalu panjang.')
  .transform(normalizePhoneNumber)
  .refine(isValidPhoneNumber, 'Nomor HP Indonesia tidak valid.');

export const registerSchema = z.object({
  nama: z.string()
    .trim()
    .min(3, 'Nama minimal 3 karakter.')
    .max(100, 'Nama maksimal 100 karakter.'),
  noHp: phoneSchema,
  email: z.string()
    .trim()
    .toLowerCase()
    .email('Alamat email tidak valid.')
    .max(254, 'Alamat email terlalu panjang.'),
  blokRumah: z.string()
    .trim()
    .min(1, 'Blok rumah wajib diisi.')
    .max(30),
  noRumah: z.string()
    .trim()
    .min(1, 'Nomor rumah wajib diisi.')
    .max(30),
  password: z.string()
    .min(8, 'Password minimal 8 karakter.')
    .max(72, 'Password maksimal 72 karakter.'),
});

/** Perubahan profil yang diizinkan: hanya nama tampilan. */
export const updateProfileNameSchema = z.object({
  nama: z.string()
    .trim()
    .min(3, 'Nama minimal 3 karakter.')
    .max(100, 'Nama maksimal 100 karakter.'),
});

export const loginSchema = z.object({
  noHp: phoneSchema,
  password: z.string().min(1, 'Password wajib diisi.'),
});

// OTP hanya untuk REGISTRATION dan RESET_PASSWORD; login tidak menggunakan OTP.
export const otpRequestSchema = z.union([
  z.object({
    noHp: phoneSchema,
    purpose: z.literal('REGISTRATION'),
  }),
  z.object({
    noHp: phoneSchema,
    purpose: z.literal('RESET_PASSWORD'),
  }),
]);

export const otpVerifySchema = z.union([
  z.object({
    noHp: phoneSchema,
    purpose: z.literal('REGISTRATION'),
    otp: z.string().regex(/^[0-9]{6}$/, 'OTP harus terdiri dari 6 digit.'),
  }),
  z.object({
    noHp: phoneSchema,
    purpose: z.literal('RESET_PASSWORD'),
    otp: z.string().regex(/^[0-9]{6}$/, 'OTP harus terdiri dari 6 digit.'),
  }),
]);

export const resetPasswordSchema = z.object({
  resetToken: z.string().min(1, 'Reset token wajib diisi.'),
  newPassword: z.string()
    .min(8, 'Password minimal 8 karakter.')
    .max(72, 'Password maksimal 72 karakter.'),
});
