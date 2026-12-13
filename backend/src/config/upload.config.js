import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { env } from './env.config.js';

const currentDir = path.dirname(fileURLToPath(import.meta.url));

/**
 * Direktori privat penyimpanan foto selfie absensi.
 * Foto tidak pernah disajikan sebagai berkas statis publik;
 * aksesnya hanya melalui endpoint terautentikasi.
 */
export const attendanceStorageDir = env.attendance.uploadDir
  ? path.resolve(env.attendance.uploadDir)
  : path.resolve(currentDir, '../../storage/attendance');

fs.mkdirSync(attendanceStorageDir, { recursive: true });

/** Mengubah nama berkas tersimpan menjadi path absolut yang aman. */
export function resolveAttendancePhotoPath(filename) {
  const base = path.basename(String(filename ?? ''));

  if (!base || base !== String(filename ?? '').trim()) {
    return null;
  }

  const absolute = path.join(attendanceStorageDir, base);

  if (!absolute.startsWith(attendanceStorageDir)) {
    return null;
  }

  return absolute;
}

/** Direktori privat penyimpanan bukti transfer pembayaran iuran. */
export const paymentStorageDir = env.attendance.uploadDir
  ? path.resolve(env.attendance.uploadDir, '..', 'payments')
  : path.resolve(currentDir, '../../storage/payments');

fs.mkdirSync(paymentStorageDir, { recursive: true });

/** Mengubah nama berkas bukti menjadi path absolut yang aman. */
export function resolvePaymentProofPath(filename) {
  const base = path.basename(String(filename ?? ''));

  if (!base || base !== String(filename ?? '').trim()) {
    return null;
  }

  const absolute = path.join(paymentStorageDir, base);

  if (!absolute.startsWith(paymentStorageDir)) {
    return null;
  }

  return absolute;
}

/** Direktori privat penyimpanan PDF surat resmi E-Surat. */
export const letterStorageDir = env.attendance.uploadDir
  ? path.resolve(env.attendance.uploadDir, '..', 'letters')
  : path.resolve(currentDir, '../../storage/letters');

fs.mkdirSync(letterStorageDir, { recursive: true });

/** Mengubah nama berkas PDF surat menjadi path absolut yang aman. */
export function resolveLetterPdfPath(filename) {
  const base = path.basename(String(filename ?? ''));

  if (!base || base !== String(filename ?? '').trim()) {
    return null;
  }

  const absolute = path.join(letterStorageDir, base);

  if (!absolute.startsWith(letterStorageDir)) {
    return null;
  }

  return absolute;
}
