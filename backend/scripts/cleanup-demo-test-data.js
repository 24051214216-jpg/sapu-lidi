#!/usr/bin/env node

/**
 * Membersihkan sisa data uji end-to-end yang ditandai "(Uji E2E)".
 *
 * Skrip hanya menyasar berita dan aspirasi milik akun demo yang judulnya
 * memuat penanda uji. Baris anak aspirasi (dukungan, komentar, riwayat
 * status) dihapus lebih dahulu dalam satu transaksi.
 *
 * Pemakaian (dari folder `backend/`):
 *   npm run demo:cleanup-test-data            # dry-run
 *   npm run demo:cleanup-test-data -- --apply # hapus setelah konfirmasi
 *   npm run demo:cleanup-test-data -- --apply --yes
 */

import readline from 'node:readline/promises';
import { stdin, stdout } from 'node:process';

import { pool } from '../src/config/database.js';

const DEMO_USER_ID = '11111111-1111-4111-8111-111111111111';
const MARKER = '(Uji E2E)';

const args = new Set(process.argv.slice(2));
const apply = args.has('--apply');
const assumeYes = args.has('--yes');

function fail(message) {
  console.error(`[GAGAL] ${message}`);
  process.exit(1);
}

async function collect(client) {
  const news = await client.query(
    `SELECT id, judul, "authorId", "createdAt"
       FROM "News"
      WHERE "authorId" = $1
        AND judul ILIKE $2
      ORDER BY "createdAt"`,
    [DEMO_USER_ID, `%${MARKER}%`],
  );

  const aspirations = await client.query(
    `SELECT id, judul, "userId", "createdAt"
       FROM "Aspiration"
      WHERE "userId" = $1
        AND judul ILIKE $2
      ORDER BY "createdAt"`,
    [DEMO_USER_ID, `%${MARKER}%`],
  );

  const aspirationIds = aspirations.rows.map((row) => row.id);

  const supports =
    aspirationIds.length === 0
      ? { rows: [] }
      : await client.query(
          `SELECT count(*)::int AS total
             FROM "AspirationSupport"
            WHERE "aspirationId" = ANY($1::uuid[])`,
          [aspirationIds],
        );

  const comments =
    aspirationIds.length === 0
      ? { rows: [] }
      : await client.query(
          `SELECT count(*)::int AS total
             FROM "AspirationComment"
            WHERE "aspirationId" = ANY($1::uuid[])`,
          [aspirationIds],
        );

  const histories =
    aspirationIds.length === 0
      ? { rows: [] }
      : await client.query(
          `SELECT count(*)::int AS total
             FROM "AspirationStatusHistory"
            WHERE "aspirationId" = ANY($1::uuid[])`,
          [aspirationIds],
        );

  return {
    news: news.rows,
    aspirations: aspirations.rows,
    supports: supports.rows[0]?.total ?? 0,
    comments: comments.rows[0]?.total ?? 0,
    histories: histories.rows[0]?.total ?? 0,
  };
}

async function run() {
  const client = await pool.connect();

  try {
    const found = await collect(client);

    console.log('');
    console.log('=== Data uji yang ditemukan ===');

    if (found.news.length === 0 && found.aspirations.length === 0) {
      console.log('Tidak ada data berpenanda "(Uji E2E)".');
      return;
    }

    for (const row of found.news) {
      console.log(`[BERITA]    ${row.judul} (${row.id})`);
    }

    for (const row of found.aspirations) {
      console.log(`[ASPIRASI]  ${row.judul} (${row.id})`);
    }

    console.log('');
    console.log(
      `Baris anak aspirasi: ${found.supports} dukungan, ` +
        `${found.comments} komentar, ${found.histories} riwayat status.`,
    );

    if (!apply) {
      console.log('');
      console.log('Mode dry-run. Tidak ada data yang dihapus.');
      console.log('Tambahkan --apply untuk menghapus setelah konfirmasi.');
      return;
    }

    if (!assumeYes) {
      if (!stdin.isTTY) {
        fail('Butuh konfirmasi. Jalankan ulang dengan --yes untuk mode non-interaktif.');
      }

      const rl = readline.createInterface({ input: stdin, output: stdout });
      const answer = await rl.question(
        'Ketik "HAPUS" untuk menghapus data uji di atas: ',
      );
      rl.close();

      if (answer.trim().toUpperCase() !== 'HAPUS') {
        console.log('Dibatalkan. Tidak ada data yang dihapus.');
        return;
      }
    }

    await client.query('BEGIN');

    const aspirationIds = found.aspirations.map((row) => row.id);

    if (aspirationIds.length > 0) {
      await client.query(
        'DELETE FROM "AspirationSupport" WHERE "aspirationId" = ANY($1::uuid[])',
        [aspirationIds],
      );
      await client.query(
        'DELETE FROM "AspirationComment" WHERE "aspirationId" = ANY($1::uuid[])',
        [aspirationIds],
      );
      await client.query(
        'DELETE FROM "AspirationStatusHistory" WHERE "aspirationId" = ANY($1::uuid[])',
        [aspirationIds],
      );
      await client.query(
        'DELETE FROM "Aspiration" WHERE id = ANY($1::uuid[])',
        [aspirationIds],
      );
    }

    if (found.news.length > 0) {
      await client.query(
        'DELETE FROM "News" WHERE id = ANY($1::uuid[])',
        [found.news.map((row) => row.id)],
      );
    }

    await client.query('COMMIT');

    console.log('');
    console.log(
      `[OK] ${found.news.length} berita dan ${found.aspirations.length} aspirasi uji dihapus.`,
    );
  } catch (error) {
    await client.query('ROLLBACK').catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

run()
  .catch((error) => {
    console.error(`[GAGAL] ${error.message}`);
    process.exitCode = 1;
  })
  .finally(async () => {
    await pool.end();
  });
