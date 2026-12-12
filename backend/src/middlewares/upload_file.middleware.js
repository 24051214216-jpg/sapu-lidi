import fs from 'node:fs';
import { randomUUID } from 'node:crypto';

import multer from 'multer';

import {
  ALLOWED_PHOTO_MIME_TYPES,
  MAX_PHOTO_BYTES,
  PHOTO_EXTENSIONS,
} from '../constants/attendance.js';
import { attendanceStorageDir } from '../config/upload.config.js';

const storage = multer.diskStorage({
  destination: attendanceStorageDir,
  filename(req, file, callback) {
    const extension = PHOTO_EXTENSIONS[file.mimetype] || 'jpg';
    callback(null, `${randomUUID()}.${extension}`);
  },
});

function fileFilter(req, file, callback) {
  if (!ALLOWED_PHOTO_MIME_TYPES.includes(file.mimetype)) {
    const error = new Error('Format foto harus JPEG atau WebP.');
    error.statusCode = 400;
    return callback(error, false);
  }

  return callback(null, true);
}

const upload = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: MAX_PHOTO_BYTES,
    files: 1,
  },
});

/** Menentukan tipe foto dari magic bytes awal berkas. */
export function detectPhotoType(buffer) {
  if (!buffer || buffer.length < 12) return null;

  // JPEG: FF D8 FF
  if (buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
    return 'image/jpeg';
  }

  // WebP: "RIFF" .... "WEBP"
  const riff = buffer.subarray(0, 4).toString('ascii');
  const webp = buffer.subarray(8, 12).toString('ascii');

  if (riff === 'RIFF' && webp === 'WEBP') {
    return 'image/webp';
  }

  return null;
}

/** Middleware upload satu foto selfie pada field `foto`. */
export function uploadAttendancePhoto(req, res, next) {
  upload.single('foto')(req, res, (error) => {
    if (!error) return next();

    if (error.code === 'LIMIT_FILE_SIZE') {
      return res.status(413).json({
        success: false,
        message: 'Ukuran foto melebihi batas 5 MB.',
      });
    }

    const statusCode = Number.isInteger(error.statusCode)
      ? error.statusCode
      : 400;

    return res.status(statusCode).json({
      success: false,
      message: statusCode >= 500
        ? 'Terjadi kesalahan pada server.'
        : error.message,
    });
  });
}

/**
 * Memastikan isi berkas benar-benar JPEG/WebP dari magic bytes.
 * Berkas yang tidak valid dihapus dari storage.
 */
export function verifyAttendancePhoto(req, res, next) {
  const file = req.file;

  if (!file) {
    return res.status(400).json({
      success: false,
      message: 'Foto selfie wajib dilampirkan.',
    });
  }

  let header;

  try {
    const fd = fs.openSync(file.path, 'r');
    header = Buffer.alloc(12);
    fs.readSync(fd, header, 0, 12, 0);
    fs.closeSync(fd);
  } catch {
    return res.status(400).json({
      success: false,
      message: 'Foto selfie tidak dapat dibaca.',
    });
  }

  const detectedType = detectPhotoType(header);

  if (!detectedType || detectedType !== file.mimetype) {
    fs.rmSync(file.path, { force: true });

    return res.status(400).json({
      success: false,
      message: 'Isi berkas bukan foto JPEG/WebP yang valid.',
    });
  }

  return next();
}
