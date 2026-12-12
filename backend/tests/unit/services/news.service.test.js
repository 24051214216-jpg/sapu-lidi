import assert from 'node:assert/strict';
import test from 'node:test';

import {
  createNews,
  deleteNews,
  formatNews,
  getNews,
  listNews,
  updateNews,
  updateNewsStatus,
} from '../../../src/services/news.service.js';

const WARGA_ID = '11111111-1111-4111-8111-111111111111';
const OTHER_WARGA_ID = '11111111-1111-4111-8111-111111111191';
const NEWS_ID = '61111111-1111-4111-8111-111111111101';

function newsRow(overrides = {}) {
  return {
    id: NEWS_ID,
    authorId: WARGA_ID,
    judul: 'Jadwal Pengambilan Sampah Berubah',
    konten:
      'Mulai pekan depan, pengambilan sampah dilakukan pukul 06.00 WIB agar tidak menumpuk di depan rumah warga.',
    kategori: 'Lingkungan',
    gambarUrl: null,
    status: 'TERBIT',
    createdAt: new Date('2026-12-06T08:00:00Z'),
    updatedAt: new Date('2026-12-06T08:00:00Z'),
    namaPenulis: 'Budi Santoso (Demo)',
    blokRumah: 'A',
    noRumah: '1',
    ...overrides,
  };
}

function validInput(overrides = {}) {
  return {
    judul: 'Kerja Bakti Minggu Ini',
    konten: 'Kerja bakti membersihkan selokan bersama warga mulai pukul 07.00 WIB.',
    kategori: 'Kerja Bakti',
    gambarUrl: null,
    ...overrides,
  };
}

function createRepository(overrides = {}) {
  const calls = {
    findNews: null,
    findNewsById: 0,
    createNews: null,
    updateNews: [],
    updateNewsStatus: [],
    softDeleteNews: 0,
  };

  return {
    calls,
    repository: {
      findNews: async (params) => {
        calls.findNews = params;
        return [newsRow()];
      },
      findNewsById: async () => {
        calls.findNewsById += 1;
        return newsRow();
      },
      createNews: async (data) => {
        calls.createNews = data;
        return newsRow({ ...data, authorId: data.authorId });
      },
      updateNews: async (id, data) => {
        calls.updateNews.push({ id, data });
        return newsRow({ id, ...data });
      },
      updateNewsStatus: async (id, status) => {
        calls.updateNewsStatus.push({ id, status });
        return newsRow({ id, status });
      },
      softDeleteNews: async () => {
        calls.softDeleteNews += 1;
        return true;
      },
      ...overrides,
    },
  };
}

test('formatNews menghasilkan label status dan penanda terbit', () => {
  const published = formatNews(newsRow());
  assert.equal(published.status, 'TERBIT');
  assert.equal(published.statusLabel, 'Terbit');
  assert.equal(published.isPublished, true);
  assert.equal(published.namaPenulis, 'Budi Santoso (Demo)');
  assert.equal(published.gambarUrl, null);

  const waiting = formatNews(newsRow({ status: 'MENUNGGU' }));
  assert.equal(waiting.statusLabel, 'Menunggu Verifikasi');
  assert.equal(waiting.isPublished, false);
});

test('listNews warga dipaksa hanya melihat yang TERBIT', async () => {
  const { calls, repository } = createRepository();

  const result = await listNews(
    { userId: WARGA_ID, role: 'WARGA', status: 'MENUNGGU' },
    repository,
  );

  assert.deepEqual(calls.findNews.statuses, ['TERBIT']);
  assert.equal(result.total, 1);
});

test('listNews pengurus dapat memfilter status apa pun', async () => {
  const { calls, repository } = createRepository();

  await listNews(
    { userId: 'ketua-1', role: 'KETUA_RT', status: 'MENUNGGU' },
    repository,
  );

  assert.deepEqual(calls.findNews.statuses, ['MENUNGGU']);
});

test('listNews pengurus tanpa filter status melihat semua status', async () => {
  const { calls, repository } = createRepository();

  await listNews({ userId: 'koor-1', role: 'KOORDINATOR' }, repository);

  assert.equal(calls.findNews.statuses, null);
});

test('listNews meneruskan kategori, cakupan, dan pencarian', async () => {
  const { calls, repository } = createRepository();

  await listNews(
    {
      userId: WARGA_ID,
      role: 'WARGA',
      kategori: 'Keamanan',
      cakupan: 'internal',
      q: 'portal',
    },
    repository,
  );

  assert.equal(calls.findNews.kategori, 'Keamanan');
  assert.deepEqual(calls.findNews.scopeCategories, ['Pengumuman', 'Keamanan']);
  assert.equal(calls.findNews.q, 'portal');
});

test('listNews menolak permintaan tanpa userId', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => listNews({ role: 'WARGA' }, repository),
    (error) => {
      assert.equal(error.statusCode, 401);
      return true;
    },
  );
});

test('createNews warga berstatus MENUNGGU', async () => {
  const { calls, repository } = createRepository();

  const news = await createNews(
    { userId: WARGA_ID, role: 'WARGA', input: validInput() },
    repository,
  );

  assert.equal(calls.createNews.status, 'MENUNGGU');
  assert.equal(calls.createNews.authorId, WARGA_ID);
  assert.equal(news.isPublished, false);
});

test('createNews pengurus langsung TERBIT', async () => {
  for (const role of ['KETUA_RT', 'KOORDINATOR']) {
    const { calls, repository } = createRepository();

    const news = await createNews(
      { userId: 'pengurus-1', role, input: validInput() },
      repository,
    );

    assert.equal(calls.createNews.status, 'TERBIT', role);
    assert.equal(news.isPublished, true, role);
  }
});

test('createNews BENDAHARA dan PETUGAS tetap sebagai pengaju (MENUNGGU)', async () => {
  for (const role of ['BENDAHARA', 'PETUGAS_KEAMANAN']) {
    const { calls, repository } = createRepository();

    await createNews(
      { userId: 'staff-1', role, input: validInput() },
      repository,
    );

    assert.equal(calls.createNews.status, 'MENUNGGU', role);
  }
});

test('getNews warga tidak dapat melihat berita yang belum terbit (404)', async () => {
  const { repository } = createRepository({
    findNewsById: async () => newsRow({ status: 'MENUNGGU' }),
  });

  await assert.rejects(
    () => getNews({ userId: OTHER_WARGA_ID, role: 'WARGA', newsId: NEWS_ID }, repository),
    (error) => {
      assert.equal(error.statusCode, 404);
      return true;
    },
  );
});

test('getNews pengurus dapat melihat berita yang belum terbit', async () => {
  const { repository } = createRepository({
    findNewsById: async () => newsRow({ status: 'MENUNGGU' }),
  });

  const news = await getNews(
    { userId: 'koor-1', role: 'KOORDINATOR', newsId: NEWS_ID },
    repository,
  );

  assert.equal(news.status, 'MENUNGGU');
});

test('updateNews penulis dapat mengubah kabarnya yang masih menunggu', async () => {
  const { repository } = createRepository({
    findNewsById: async () => newsRow({ status: 'MENUNGGU' }),
  });

  const news = await updateNews(
    {
      userId: WARGA_ID,
      role: 'WARGA',
      newsId: NEWS_ID,
      input: { judul: 'Judul Revisi Kabar' },
    },
    repository,
  );

  assert.equal(news.judul, 'Judul Revisi Kabar');
});

test('updateNews warga lain tidak dapat mengubah berita (403)', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => updateNews(
      {
        userId: OTHER_WARGA_ID,
        role: 'WARGA',
        newsId: NEWS_ID,
        input: { judul: 'Judul Bajakan' },
      },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
});

test('updateNews pengurus dapat mengubah berita siapa pun', async () => {
  const { repository } = createRepository();

  const news = await updateNews(
    {
      userId: 'ketua-1',
      role: 'KETUA_RT',
      newsId: NEWS_ID,
      input: { konten: 'Isi berita yang telah diperbarui oleh pengurus RT.' },
    },
    repository,
  );

  assert.match(news.konten, /diperbarui/);
});

test('updateNewsStatus pengurus dapat menerbitkan kabar menunggu', async () => {
  const { repository } = createRepository({
    findNewsById: async () => newsRow({ status: 'MENUNGGU' }),
  });

  const news = await updateNewsStatus(
    { userId: 'ketua-1', role: 'KETUA_RT', newsId: NEWS_ID, status: 'TERBIT' },
    repository,
  );

  assert.equal(news.status, 'TERBIT');
});

test('updateNewsStatus menolak transisi dari DITOLAK (final)', async () => {
  const { repository } = createRepository({
    findNewsById: async () => newsRow({ status: 'DITOLAK' }),
  });

  await assert.rejects(
    () => updateNewsStatus(
      { userId: 'ketua-1', role: 'KETUA_RT', newsId: NEWS_ID, status: 'TERBIT' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('updateNewsStatus menolak warga dan status yang sama', async () => {
  const { repository } = createRepository();

  await assert.rejects(
    () => updateNewsStatus(
      { userId: WARGA_ID, role: 'WARGA', newsId: NEWS_ID, status: 'DITOLAK' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );

  await assert.rejects(
    () => updateNewsStatus(
      { userId: 'ketua-1', role: 'KETUA_RT', newsId: NEWS_ID, status: 'TERBIT' },
      repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 409);
      return true;
    },
  );
});

test('deleteNews pengurus dapat mengarsipkan; warga lain tidak', async () => {
  const manager = createRepository();
  await deleteNews(
    { userId: 'ketua-1', role: 'KETUA_RT', newsId: NEWS_ID },
    manager.repository,
  );
  assert.equal(manager.calls.softDeleteNews, 1);

  const outsider = createRepository();
  await assert.rejects(
    () => deleteNews(
      { userId: OTHER_WARGA_ID, role: 'WARGA', newsId: NEWS_ID },
      outsider.repository,
    ),
    (error) => {
      assert.equal(error.statusCode, 403);
      return true;
    },
  );
  assert.equal(outsider.calls.softDeleteNews, 0);
});
