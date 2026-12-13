#!/usr/bin/env node

/**
 * Pemeriksaan kesiapan demo SapuLidi.
 *
 * Menjalankan backend yang sudah aktif, lalu memeriksa:
 * 1. health check,
 * 2. login akun demo,
 * 3. profil warga,
 * 4. ringkasan keuangan,
 * 5. daftar buku tamu,
 * 6. katalog dan riwayat e-surat.
 * 7. katalog inventaris dan riwayat peminjaman.
 * 8. daftar laporan SOS.
 * 9. daftar kegiatan agenda.
 * 10. daftar absensi.
 * 11. daftar berita.
 * 12. daftar notifikasi.
 * 13. daftar aspirasi.
 *
 * Pemakaian:
 *   node scripts/verify-demo.js
 *   BASE_URL=http://localhost:3000 node scripts/verify-demo.js
 */

const baseUrl = (
  process.env.BASE_URL ||
  `http://localhost:${process.env.PORT || 3000}`
).replace(/\/+$/, '');

const demoNoHp = process.env.DEMO_NO_HP || '081200000001';
const demoPassword = process.env.DEMO_PASSWORD || 'DemoSapuLidi2026!';

const checks = [];

function record(name, ok, detail) {
  checks.push({ name, ok, detail });
  const mark = ok ? 'OK  ' : 'GAGAL';
  console.log(`[${mark}] ${name}${detail ? ` — ${detail}` : ''}`);
}

async function requestJson(path, options = {}) {
  const response = await fetch(`${baseUrl}${path}`, options);
  let body = null;

  try {
    body = await response.json();
  } catch {
    body = null;
  }

  return { response, body };
}

function fail(message) {
  throw new Error(message);
}

async function run() {
  console.log(`Memeriksa ${baseUrl}\n`);

  const health = await requestJson('/api/health');
  record(
    'Health check',
    health.response.ok && health.body?.success === true,
    health.body?.message,
  );

  const login = await requestJson('/api/v1/auth/login', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ noHp: demoNoHp, password: demoPassword }),
  });

  const token = login.body?.data?.accessToken;
  const user = login.body?.data?.user;

  record(
    'Login akun demo',
    login.response.ok && Boolean(token),
    user ? `${user.nama} (${user.role})` : login.body?.message,
  );

  if (!token) {
    fail('Token tidak diterima; pemeriksaan berikutnya dilewati.');
  }

  const authHeaders = { Authorization: `Bearer ${token}` };

  const me = await requestJson('/api/v1/auth/me', { headers: authHeaders });
  record(
    'Profil /auth/me',
    me.response.ok &&
      me.body?.success === true &&
      Boolean(me.body?.data?.nama),
    me.body?.data?.blokRumah
      ? `Blok ${me.body.data.blokRumah} No. ${me.body.data.noRumah}`
      : me.body?.message,
  );

  const finance = await requestJson('/api/v1/finance/summary', {
    headers: authHeaders,
  });
  const kas = finance.body?.data?.kas;

  record(
    'Ringkasan keuangan',
    finance.response.ok &&
      finance.body?.success === true &&
      kas != null,
    kas
      ? `saldo Rp${Number(kas.saldo).toLocaleString('id-ID')}, ` +
        `${finance.body.data.tagihan?.length ?? 0} tagihan, ` +
        `${finance.body.data.pembayaran?.length ?? 0} pembayaran`
      : finance.body?.message,
  );

  const guests = await requestJson('/api/v1/guests', {
    headers: authHeaders,
  });
  const guestList = guests.body?.data?.guests;

  record(
    'Daftar buku tamu',
    guests.response.ok &&
      guests.body?.success === true &&
      Array.isArray(guestList),
    Array.isArray(guestList)
      ? `${guestList.length} laporan tamu`
      : guests.body?.message,
  );

  const letterTypes = await requestJson('/api/v1/letters/types', {
    headers: authHeaders,
  });
  const typeList = letterTypes.body?.data?.types;

  const letters = await requestJson('/api/v1/letters', {
    headers: authHeaders,
  });
  const letterList = letters.body?.data?.letters;

  record(
    'Katalog & riwayat e-surat',
    letterTypes.response.ok &&
      letterTypes.body?.success === true &&
      Array.isArray(typeList) &&
      typeList.length > 0 &&
      letters.response.ok &&
      letters.body?.success === true &&
      Array.isArray(letterList),
    Array.isArray(typeList) && Array.isArray(letterList)
      ? `${typeList.length} jenis surat, ${letterList.length} pengajuan`
      : letters.body?.message || letterTypes.body?.message,
  );

  const inventoryAssets = await requestJson('/api/v1/inventory/assets', {
    headers: authHeaders,
  });
  const assetList = inventoryAssets.body?.data?.assets;

  record(
    'Katalog inventaris',
    inventoryAssets.response.ok &&
      inventoryAssets.body?.success === true &&
      Array.isArray(assetList),
    Array.isArray(assetList)
      ? `${assetList.length} aset`
      : inventoryAssets.body?.message,
  );

  const loans = await requestJson('/api/v1/loans', {
    headers: authHeaders,
  });
  const loanList = loans.body?.data?.loans;

  record(
    'Riwayat peminjaman',
    loans.response.ok &&
      loans.body?.success === true &&
      Array.isArray(loanList),
    Array.isArray(loanList)
      ? `${loanList.length} permohonan`
      : loans.body?.message,
  );

  const emergencies = await requestJson('/api/v1/emergencies', {
    headers: authHeaders,
  });
  const emergencyList = emergencies.body?.data?.sosRequests;

  record(
    'Daftar laporan SOS',
    emergencies.response.ok &&
      emergencies.body?.success === true &&
      Array.isArray(emergencyList),
    Array.isArray(emergencyList)
      ? `${emergencyList.length} laporan`
      : emergencies.body?.message,
  );

  const events = await requestJson('/api/v1/events', {
    headers: authHeaders,
  });
  const eventList = events.body?.data?.events;

  record(
    'Daftar kegiatan agenda',
    events.response.ok &&
      events.body?.success === true &&
      Array.isArray(eventList),
    Array.isArray(eventList)
      ? `${eventList.length} kegiatan`
      : events.body?.message,
  );

  const attendances = await requestJson('/api/v1/attendances', {
    headers: authHeaders,
  });
  const attendanceList = attendances.body?.data?.attendances;

  record(
    'Daftar absensi',
    attendances.response.ok &&
      attendances.body?.success === true &&
      Array.isArray(attendanceList),
    Array.isArray(attendanceList)
      ? `${attendanceList.length} absensi`
      : attendances.body?.message,
  );

  const news = await requestJson('/api/v1/news?limit=3', {
    headers: authHeaders,
  });
  const newsList = news.body?.data?.news;

  record(
    'Daftar berita',
    news.response.ok &&
      news.body?.success === true &&
      Array.isArray(newsList),
    Array.isArray(newsList)
      ? `${newsList.length} berita`
      : news.body?.message,
  );

  const notifications = await requestJson('/api/v1/notifications', {
    headers: authHeaders,
  });
  const notificationList = notifications.body?.data?.notifications;

  record(
    'Daftar notifikasi',
    notifications.response.ok &&
      notifications.body?.success === true &&
      Array.isArray(notificationList),
    Array.isArray(notificationList)
      ? `${notificationList.length} notifikasi, ${notifications.body.data.unreadCount ?? 0} belum dibaca`
      : notifications.body?.message,
  );

  const aspirations = await requestJson('/api/v1/aspirations?limit=3', {
    headers: authHeaders,
  });
  const aspirationList = aspirations.body?.data?.aspirations;

  record(
    'Daftar aspirasi',
    aspirations.response.ok &&
      aspirations.body?.success === true &&
      Array.isArray(aspirationList),
    Array.isArray(aspirationList)
      ? `${aspirationList.length} aspirasi`
      : aspirations.body?.message,
  );
}

run()
  .catch((error) => {
    record('Pemeriksaan berhenti', false, error.message);
  })
  .finally(() => {
    const failed = checks.filter((check) => !check.ok);

    console.log('');

    if (failed.length === 0) {
      console.log('Semua pemeriksaan lulus. Aplikasi siap didemokan.');
      process.exit(0);
    }

    console.log(`${failed.length} pemeriksaan gagal.`);
    console.log('Pastikan backend berjalan, database berisi seed demo, dan');
    console.log('akun demo dapat login.');
    process.exit(1);
  });
