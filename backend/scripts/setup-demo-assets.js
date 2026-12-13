#!/usr/bin/env node

/**
 * Menyalin aset demo dari repository ke storage privat backend.
 *
 * Aset sumber disimpan di `database/seed-assets/` agar ikut Git, sedangkan
 * `backend/storage/` di-ignore. Jalankan skrip ini setelah meng-clone
 * repository atau setelah seed demo dijalankan.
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

import { paymentStorageDir } from '../src/config/upload.config.js';

const currentDir = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(currentDir, '../..');
const sourceDir = path.join(repoRoot, 'database', 'seed-assets', 'payments');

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

console.log('');

if (checkOnly) {
  if (missing > 0 || different > 0) {
    fail(
      `${missing} aset belum tersalin dan ${different} aset berbeda. ` +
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
