#!/usr/bin/env node

/**
 * Menggeser jendela waktu event demo absensi agar kegiatan tampak
 * "sedang berlangsung" saat presentasi.
 *
 * Yang diubah hanya kolom `mulaiAt` dan `selesaiAt` pada satu baris Event.
 * ID event dan seluruh riwayat Attendance tidak disentuh.
 *
 * Pemakaian (dari folder `backend/`):
 *   npm run demo:shift-event
 *   npm run demo:shift-event -- --start "2026-12-13T19:00:00+07:00" --duration-hours 3
 *   npm run demo:shift-event -- --start "..." --end "..." --apply
 *
 * Opsi:
 *   --event-id <uuid>        default event "Kerja Bakti Hari Ini (Demo)"
 *   --start <ISO>            default: sekarang - 15 menit
 *   --end <ISO>              default: start + durasi
 *   --duration-hours <n>     default 4, dipakai bila --end tidak diisi
 *   --apply                  benar-benar menyimpan perubahan
 *   --yes                    lewati konfirmasi interaktif (untuk otomasi)
 *
 * Tanpa `--apply`, skrip hanya menampilkan rencana (dry-run).
 */

import readline from 'node:readline/promises';
import { stdin, stdout } from 'node:process';

import { pool } from '../src/config/database.js';

const DEFAULT_EVENT_ID = '51111111-1111-4111-8111-111111111104';

const args = process.argv.slice(2);
const apply = args.includes('--apply');
const assumeYes = args.includes('--yes');

function readOption(name) {
  const index = args.indexOf(name);

  if (index === -1) return undefined;
  return args[index + 1];
}

function fail(message) {
  console.error(`[GAGAL] ${message}`);
  process.exit(1);
}

function parseDate(value, label) {
  const date = new Date(value);

  if (Number.isNaN(date.getTime())) {
    fail(`${label} tidak valid: ${value}`);
  }

  return date;
}

function formatDate(date) {
  return new Intl.DateTimeFormat('id-ID', {
    dateStyle: 'full',
    timeStyle: 'short',
    timeZone: 'Asia/Jakarta',
  }).format(date);
}

// Kolom "mulaiAt"/"selesaiAt" bertipe timestamp tanpa zona waktu dan seluruh
// aplikasi memperlakukannya sebagai waktu dinding Asia/Jakarta. Karena itu
// nilai yang ditulis ke database harus berupa string waktu dinding WIB,
// bukan ISO UTC: mengirim toISOString() menggeser jadwal 7 jam saat dibaca
// kembali oleh pg pada proses bertimezone WIB.
function formatDbTimestamp(date) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Jakarta',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hourCycle: 'h23',
  }).formatToParts(date);

  const value = {};
  for (const part of parts) {
    if (part.type !== 'literal') {
      value[part.type] = part.value;
    }
  }

  return `${value.year}-${value.month}-${value.day} ${value.hour}:${value.minute}:${value.second}`;
}

async function run() {
  const eventId = readOption('--event-id') ?? DEFAULT_EVENT_ID;
  const durationHours = Number(readOption('--duration-hours') ?? 4);

  if (!Number.isFinite(durationHours) || durationHours <= 0 || durationHours > 12) {
    fail('--duration-hours harus antara 1 dan 12 jam.');
  }

  const start = readOption('--start')
    ? parseDate(readOption('--start'), '--start')
    : new Date(Date.now() - 15 * 60 * 1000);

  const end = readOption('--end')
    ? parseDate(readOption('--end'), '--end')
    : new Date(start.getTime() + durationHours * 60 * 60 * 1000);

  if (end <= start) {
    fail('Waktu selesai harus setelah waktu mulai.');
  }

  const eventResult = await pool.query(
    `SELECT id, judul, "mulaiAt", "selesaiAt"
       FROM "Event"
      WHERE id = $1`,
    [eventId],
  );

  const event = eventResult.rows[0];

  if (!event) {
    fail(`Event dengan id ${eventId} tidak ditemukan.`);
  }

  const attendanceResult = await pool.query(
    `SELECT count(*)::int AS total
       FROM "Attendance"
      WHERE "eventId" = $1`,
    [eventId],
  );

  const attendanceTotal = attendanceResult.rows[0]?.total ?? 0;
  const now = new Date();
  const coversNow = start <= now && now < end;

  console.log('');
  console.log('=== Rencana pergeseran event demo ===');
  console.log(`Event      : ${event.judul}`);
  console.log(`ID         : ${event.id}`);
  console.log(`Jadwal kini : ${formatDate(event.mulaiAt)}`);
  console.log(`             s.d. ${formatDate(event.selesaiAt)}`);
  console.log('');
  console.log(`Diusulkan  : ${formatDate(start)}`);
  console.log(`             s.d. ${formatDate(end)}`);
  console.log(`Absensi    : ${attendanceTotal} riwayat (tidak diubah)`);
  console.log('');

  if (!coversNow) {
    console.log(
      '[PERINGATAN] Jendela usulan tidak mencakup waktu sekarang, sehingga ' +
        'tombol "Absen Sekarang" tetap tidak akan muncul.',
    );
  }

  if (!apply) {
    console.log('Mode dry-run. Tidak ada data yang diubah.');
    console.log('Tambahkan --apply untuk menyimpan perubahan.');
    return;
  }

  if (!assumeYes) {
    if (!stdin.isTTY) {
      fail('Butuh konfirmasi. Jalankan ulang dengan --yes untuk mode non-interaktif.');
    }

    const rl = readline.createInterface({ input: stdin, output: stdout });
    const answer = await rl.question(
      'Ketik "YA" untuk menggeser jadwal event ini: ',
    );
    rl.close();

    if (answer.trim().toUpperCase() !== 'YA') {
      console.log('Dibatalkan. Tidak ada data yang diubah.');
      return;
    }
  }

  const updated = await pool.query(
    `UPDATE "Event"
        SET "mulaiAt" = $2,
            "selesaiAt" = $3,
            "updatedAt" = NOW()
      WHERE id = $1
      RETURNING id, judul, "mulaiAt", "selesaiAt"`,
    [eventId, formatDbTimestamp(start), formatDbTimestamp(end)],
  );

  const row = updated.rows[0];

  console.log('');
  console.log('[OK] Jadwal event diperbarui.');
  console.log(`Event      : ${row.judul}`);
  console.log(`Jendela    : ${formatDate(row.mulaiAt)} s.d. ${formatDate(row.selesaiAt)}`);
  console.log(`Absensi    : ${attendanceTotal} riwayat tetap utuh.`);
}

run()
  .catch((error) => {
    console.error(`[GAGAL] ${error.message}`);
    process.exitCode = 1;
  })
  .finally(async () => {
    await pool.end();
  });
