import fs from 'node:fs';
import { randomUUID } from 'node:crypto';

import multer from 'multer';

import {
  ALLOWED_PROOF_MIME_TYPES,
  MAX_PROOF_BYTES,
  PROOF_EXTENSIONS,
} from '../constants/finance.js';
import { paymentStorageDir } from '../config/upload.config.js';

const storage = multer.diskStorage({
  destination: paymentStorageDir,
  filename(req, file, callback) {
    const extension = PROOF_EXTENSIONS[file.mimetype] || 'jpg';
    callback(null, `${randomUUID()}.${extension}`);
  },
});

function fileFilter(req, file, callback) {
  if (!ALLOWED_PROOF_MIME_TYPES.includes(file.mimetype)) {
    const error = new Error('Format bukti transfer harus JPEG, PNG, atau WebP.');
    error.statusCode = 400;
    return callback(error, false);
  }

  return callback(null, true);
}

const upload = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: MAX_PROOF_BYTES,
    files: 1,
  },
});

/** Menentukan tipe gambar dari magic bytes awal berkas. */
export function detectImageType(buffer) {
  if (!buffer || buffer.length < 12) return null;

  // JPEG: FF D8 FF
  if (buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
    return 'image/jpeg';
  }

  // PNG: 89 50 4E 47 0D 0A 1A 0A
  if (
    buffer[0] === 0x89 &&
    buffer[1] === 0x50 &&
    buffer[2] === 0x4e &&
    buffer[3] === 0x47
  ) {
    return 'image/png';
  }

  // WebP: "RIFF" .... "WEBP"
  const riff = buffer.subarray(0, 4).toString('ascii');
  const webp = buffer.subarray(8, 12).toString('ascii');

  if (riff === 'RIFF' && webp === 'WEBP') {
    return 'image/webp';
  }

  return null;
}

/** Middleware upload satu berkas bukti pada field `bukti`. */
export function uploadPaymentProof(req, res, next) {
  upload.single('bukti')(req, res, (error) => {
    if (!error) return next();

    if (error.code === 'LIMIT_FILE_SIZE') {
      return res.status(413).json({
        success: false,
        message: 'Ukuran bukti transfer melebihi batas 5 MB.',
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
 * Memastikan isi berkas benar-benar JPEG/PNG/WebP dari magic bytes.
 * Berkas yang tidak valid dihapus dari storage.
 */
export function verifyPaymentProofFile(req, res, next) {
  const file = req.file;

  if (!file) {
    return res.status(400).json({
      success: false,
      message: 'Bukti transfer wajib dilampirkan.',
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
      message: 'Bukti transfer tidak dapat dibaca.',
    });
  }

  const detectedType = detectImageType(header);

  if (!detectedType || detectedType !== file.mimetype) {
    fs.rmSync(file.path, { force: true });

    return res.status(400).json({
      success: false,
      message: 'Isi berkas bukan gambar JPEG/PNG/WebP yang valid.',
    });
  }

  return next();
}
