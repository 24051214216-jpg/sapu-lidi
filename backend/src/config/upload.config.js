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

/**
 * Mengubah path relatif (boleh mengandung subfolder, mis. `demo/bukti.jpg`)
 * menjadi path absolut di dalam direktori penyimpanan privat.
 *
 * Path absolut, segmen `..`, dan karakter NUL ditolak agar tidak dapat
 * keluar dari direktori penyimpanan.
 */
function resolvePrivateStoragePath(baseDir, filename) {
  const value = String(filename ?? '').trim();

  if (!value || value.includes('\0') || path.isAbsolute(value)) {
    return null;
  }

  // Tolak path absolut gaya Windows juga saat kode berjalan di Linux.
  if (/^[a-zA-Z]:/.test(value) || /^[\\/]/.test(value)) {
    return null;
  }

  const segments = value
    .replace(/\\/g, '/')
    .split('/')
    .filter((segment) => segment.length > 0 && segment !== '.');

  if (segments.length === 0 || segments.includes('..')) {
    return null;
  }

  const root = path.resolve(baseDir);
  const absolute = path.resolve(root, ...segments);

  if (!absolute.startsWith(root + path.sep)) {
    return null;
  }

  return absolute;
}

/** Mengubah nama berkas bukti menjadi path absolut yang aman. */
export function resolvePaymentProofPath(filename) {
  return resolvePrivateStoragePath(paymentStorageDir, filename);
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
