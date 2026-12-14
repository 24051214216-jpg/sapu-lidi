#!/usr/bin/env node

/**
 * Menyalin aset demo dari repository ke storage privat backend.
 *
 * Aset sumber disimpan di `database/seed-assets/` agar ikut Git, sedangkan
 * `backend/storage/` di-ignore. Jalankan skrip ini setelah meng-clone
 * repository atau setelah seed demo dijalankan.
 *
 * Selain bukti transfer, skrip ini juga memastikan foto absensi demo
 * (`Attendance.fotoSelfie`) berisi aset selfie demo. Data demo lama pernah
 * terisi berkas yang sama dengan bukti transfer; berkas seperti itu
 * diperbaiki di sini, sedangkan foto selfie asli (isi berbeda) tidak disentuh.
 *
 * Pemakaian:
 *   npm run setup:demo-assets
 *   npm run setup:demo-assets -- --check
 *   npm run setup:demo-assets -- --force
 *
 * Opsi:
 *   --check  hanya memeriksa kelengkapan berkas, tidak menyalin
 *   --force  timpa berkas tujuan yang sudah ada
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import {
  attendanceStorageDir,
  paymentStorageDir,
} from '../src/config/upload.config.js';
import { pool } from '../src/config/database.js';

const currentDir = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(currentDir, '../..');
const sourceDir = path.join(repoRoot, 'database', 'seed-assets', 'payments');
const selfieAsset = path.join(
  repoRoot,
  'database',
  'seed-assets',
  'attendance',
  'demo',
  'selfie-kerja-bakti.jpg',
);
const transferAsset = path.join(sourceDir, 'demo', 'bukti-transfer-november.jpg');

const args = new Set(process.argv.slice(2));
const checkOnly = args.has('--check');
const force = args.has('--force');

function listFiles(directory, base = directory) {
  return fs.readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const absolute = path.join(directory, entry.name);

    if (entry.isDirectory()) {
      return listFiles(absolute, base);
    }

    return [path.relative(base, absolute)];
  });
}

function fail(message) {
  console.error(`[GAGAL] ${message}`);
  process.exit(1);
}

if (!fs.existsSync(sourceDir)) {
  fail(`Folder aset demo tidak ditemukan: ${sourceDir}`);
}

const relativeFiles = listFiles(sourceDir);

if (relativeFiles.length === 0) {
  fail(`Tidak ada aset demo di ${sourceDir}`);
}

console.log(`Sumber : ${sourceDir}`);
console.log(`Tujuan : ${paymentStorageDir}`);
console.log('');

let copied = 0;
let skipped = 0;
let missing = 0;
let different = 0;
let attendanceIssues = 0;
let attendanceFixed = 0;

for (const relativeFile of relativeFiles) {
  const sourceFile = path.join(sourceDir, relativeFile);
  const targetFile = path.join(paymentStorageDir, relativeFile);
  const exists = fs.existsSync(targetFile);
  const sourceBytes = fs.readFileSync(sourceFile);
  const sameContent =
    exists &&
    fs.statSync(targetFile).isFile() &&
    sourceBytes.equals(fs.readFileSync(targetFile));

  if (checkOnly) {
    if (!exists) {
      missing += 1;
      console.log(`[HILANG] ${relativeFile}`);
    } else if (!sameContent) {
      different += 1;
      console.log(`[BERBEDA] ${relativeFile}`);
    } else {
      console.log(`[OK]    ${relativeFile}`);
    }
    continue;
  }

  if (exists && !force) {
    skipped += 1;
    console.log(
      sameContent
        ? `[LEWATI] ${relativeFile} (isi sudah sama)`
        : `[LEWATI] ${relativeFile} (isi berbeda; pakai --force untuk menimpa)`,
    );
    continue;
  }

  fs.mkdirSync(path.dirname(targetFile), { recursive: true });
  fs.copyFileSync(sourceFile, targetFile);
  copied += 1;
  console.log(`[SALIN] ${relativeFile}`);
}

// Foto absensi demo harus berisi aset selfie, bukan bukti transfer.
try {
  if (!fs.existsSync(selfieAsset)) {
    throw new Error(`Aset selfie demo tidak ditemukan: ${selfieAsset}`);
  }

  const selfieBytes = fs.readFileSync(selfieAsset);
  const transferBytes = fs.existsSync(transferAsset)
    ? fs.readFileSync(transferAsset)
    : null;

  const { rows } = await pool.query(
    `SELECT id, "fotoSelfie" FROM public."Attendance"`,
  );

  for (const row of rows) {
    const rawValue = String(row.fotoSelfie ?? '').trim();

    if (!rawValue) continue;

    const baseName = path.basename(rawValue);
    const targetFile = path.join(attendanceStorageDir, baseName);
    const exists = fs.existsSync(targetFile);
    const hasWrongContent =
      exists &&
      transferBytes !== null &&
      fs.readFileSync(targetFile).equals(transferBytes);
    const needsPathFix = rawValue !== baseName;

    if (checkOnly) {
      if (!exists || hasWrongContent || needsPathFix) {
        attendanceIssues += 1;
        console.log(
          `[PERLU DIPERBAIKI] absensi ${row.id}: fotoSelfie=${rawValue}` +
            `${exists ? '' : ' (berkas tidak ada)'}` +
            `${hasWrongContent ? ' (isi adalah bukti transfer)' : ''}` +
            `${needsPathFix ? ' (path mengandung folder)' : ''}`,
        );
      }
      continue;
    }

    if (needsPathFix) {
      await pool.query(
        `UPDATE public."Attendance" SET "fotoSelfie" = $2 WHERE id = $1`,
        [row.id, baseName],
      );
      attendanceFixed += 1;
      console.log(
        `[PERBAIKI] absensi ${row.id}: fotoSelfie ${rawValue} -> ${baseName}`,
      );
    }

    if (!exists) {
      fs.mkdirSync(path.dirname(targetFile), { recursive: true });
      fs.copyFileSync(selfieAsset, targetFile);
      attendanceFixed += 1;
      console.log(`[SALIN] attendance/${baseName}`);
    } else if (hasWrongContent) {
      fs.copyFileSync(selfieAsset, targetFile);
      attendanceFixed += 1;
      console.log(
        `[PERBAIKI] attendance/${baseName} (sebelumnya berisi bukti transfer)`,
      );
    }
  }
} catch (error) {
  attendanceIssues += 1;
  console.log(
    `[PERINGATAN] Pemeriksaan foto absensi demo dilewati: ${error.message}`,
  );
} finally {
  await pool.end().catch(() => {});
}

console.log('');

if (checkOnly) {
  if (missing > 0 || different > 0 || attendanceIssues > 0) {
    const problems = [];
    if (missing > 0) problems.push(`${missing} aset belum tersalin`);
    if (different > 0) problems.push(`${different} aset berbeda`);
    if (attendanceIssues > 0) {
      problems.push(`${attendanceIssues} foto absensi demo perlu diperbaiki`);
    }
    fail(
      `${problems.join(', ')}. ` +
        'Jalankan tanpa --check' +
        (different > 0 ? ' -- --force.' : '.'),
    );
  }

  console.log('Semua aset demo sudah tersedia dan identik dengan sumber.');
  process.exit(0);
}

console.log(
  `Selesai: ${copied} disalin, ${skipped} dilewati, ${relativeFiles.length} total.`,
);
console.log(
  `Foto absensi demo: ${attendanceFixed} ditambah/diperbaiki berbasis aset selfie demo.`,
);
